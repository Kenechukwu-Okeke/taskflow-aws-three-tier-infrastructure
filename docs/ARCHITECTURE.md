# Architecture

Status: the remote state backend and the dev network, security groups, IAM roles, database, application image, load balancer, Auto Scaling Group and monitoring are deployed, in dev. Prod was deployed, tested and removed. On GitHub, checks and plans pass, and an approved apply to dev succeeded. See [ENVIRONMENTS.md](ENVIRONMENTS.md).

## Repositories
| Repository | Contents |
|---|---|
| `taskflow-aws-three-tier-infrastructure` | Terraform, Packer, Ansible, CI/CD, project documentation |
| [`taskflow`](https://github.com/Kenechukwu-Okeke/taskflow) | Application source and database migrations |

The image build takes the application from the `taskflow` repository at a chosen commit or tag.

## Requirements
1. All AWS infrastructure is created by Terraform, from reusable modules.
2. Servers are configured by Ansible, run by Packer to build a machine image.
3. Traffic is spread across instances in two Availability Zones; failed instances are replaced.
4. The database is not reachable from the internet.
5. Dev and prod share modules and have separate state.
6. No SSH ingress; administration is through Session Manager.
7. Access follows least privilege.

## Diagram
![Architecture, development: the request path from browser to database, with security groups, secrets and monitoring, plus the bootstrap, image build and release pipeline.](diagrams/architecture-dev.png)

*Architecture, development: the request path from browser to database, with security groups, secrets and monitoring, plus the bootstrap, image build and release pipeline.*

![Architecture, production, as written in the code: a NAT Gateway in each zone and a Multi-AZ database, plus the bootstrap, image build and release pipeline. The HTTPS version was never applied to prod.](diagrams/architecture-prod.png)

*Architecture, production, as written in the code: a NAT Gateway in each zone and a Multi-AZ database, plus the bootstrap, image build and release pipeline. The HTTPS version was never applied to prod.*

## Subnets
| Subnet | AZ | CIDR |
|---|---|---|
| Public A / B | us-east-1a / b | 10.0.1.0/24, 10.0.2.0/24 |
| Private app A / B | us-east-1a / b | 10.0.11.0/24, 10.0.12.0/24 |
| Private database A / B | us-east-1a / b | 10.0.21.0/24, 10.0.22.0/24 |

## Traffic rules
| From | To | Port |
|---|---|---|
| Internet | ALB | 443, and 80 (redirect only) |
| ALB | App instances | 80 (Nginx) |
| App instances | RDS | 5432 |

Express listens on port 5000 behind Nginx and is not exposed outside the instance.

## Decisions
| Decision | Reason | Trade-off |
|---|---|---|
| Nginx and API share one instance | Simpler and cheaper | Web and app tiers are logical, not separate compute |
| Ansible builds an AMI through Packer | Replacement instances start already configured | A change needs a new image and instance refresh |
| One NAT Gateway in dev, one per AZ in prod | Cost in dev, availability in prod | Dev loses outbound access if that AZ fails |
| S3 native state locking | No DynamoDB table to manage | Needs Terraform 1.10 or later |
| Health check does not query the database | A database outage must not replace healthy servers | Database health needs its own monitoring |

## Routing
| Route table | Subnets | Default route |
|---|---|---|
| public | Public A, B | Internet Gateway |
| app (one per zone) | Private app A, B | NAT Gateway (dev: one shared) |
| db | Private database A, B | None |

The VPC's default security group has all its rules removed.

## Database and secrets
| Item | Dev | Prod (planned) |
|---|---|---|
| Engine | PostgreSQL 16, encrypted, not public | same |
| Size | `db.t4g.micro`, 20 GB | decided in Phase 9 |
| Multi-AZ | No | Yes |
| Backups kept | 1 day | 7 days or more |
| Deletion protection / final snapshot | Off / skipped | On / required |

Secrets `taskflow/<env>/database` (username, password) and `taskflow/<env>/jwt` are in Secrets Manager. Passwords are generated as ephemeral values and written through write-only arguments, so they are not in Terraform state. The app must connect with TLS (`sslmode=require`). The host name is not secret and is a Terraform output.

RDS-managed passwords were not used: they rotate automatically, and the app reads its secret only at startup.

## Server image
Packer builds it from Amazon Linux 2023 on a private instance reached through Session Manager (no inbound rules), and Ansible configures it.

| Role | Does |
|---|---|
| `common` | Package updates, utilities, CloudWatch agent (configured in Phase 8) |
| `webserver` | Nginx: serves the React build, proxies `/api/` and `/health` to port 5000 |
| `application` | Node.js 22, builds the chosen app commit, systemd service |

At boot, the instance's user data writes `/etc/taskflow/app.env` (region, secret names, database host; nothing secret) and starts `taskflow`. The start script reads the secrets into the process environment, applies database migrations, then starts the API.

Ansible runs only during the image build, so there is no dynamic inventory or management runner. A change means a new image.

## Load balancing and scaling
| Item | Dev |
|---|---|
| Listener | HTTPS 443; HTTP 80 redirects to it |
| Health check | `GET /health` every 5 s; 2 failures mark a target unhealthy |
| Instances | 2 to 4 `t3.micro`, both zones, no public IP |
| Replacement | Auto Scaling uses the load balancer's health checks |
| Scaling | Target tracking, 50% average CPU |
| New image | Change `app_ami_id`; a rolling instance refresh adds new instances before removing old ones |

## Monitoring, logging and backups
| Item | Detail |
|---|---|
| Logs | CloudWatch agent sends app, Nginx access and error, and system logs to `/taskflow/<env>/*` (dev: 7 days) |
| Metrics | AWS metrics plus memory and disk from the agent |
| Alarms | 11, emailed through SNS |
| Dashboard | `taskflow-<env>`: traffic, targets, capacity, servers, database |
| Audit | CloudTrail, all regions, 90 days, in `terraform/bootstrap` (account-wide) |
| Backups | RDS automated backups (dev: 1 day); restore not yet tested |

See [OPERATIONS.md](OPERATIONS.md) for how to use them.

## Identities
| Identity | Permissions |
|---|---|
| `taskflow-<env>-app` (app servers) | Session Manager; read secrets under `taskflow/<env>/`; write logs under `/taskflow/<env>/`; publish `CWAgent` metrics; read EC2 tags (for the metric dimensions) |
| `taskflow-<env>-packer` (image build instance) | Session Manager only; its security group allows outbound HTTPS only |
| `Terraform_User` (runs Terraform and Packer) | `AdministratorAccess` |

Outbound from app servers is limited to HTTPS (443) and the database (5432).

## Terraform state
| Item | Value |
|---|---|
| Bucket | `taskflow-tfstate-2271f8a5` (versioned, encrypted, private, TLS only) |
| Keys | `three-tier/{bootstrap,dev,prod}/terraform.tfstate` |
| Locking | S3 native lockfile |
| Old versions | Expire after 90 days |

`terraform/bootstrap/` creates the bucket. It was first applied with local state, which was then migrated into the bucket. On a new account, remove `backend.tf`, apply, restore it and run `terraform init -migrate-state`.

## Known gaps
- Terraform runs as the IAM user `Terraform_User` with a long-lived access key. IAM Identity Center would give temporary credentials.
- `Terraform_User` has `AdministratorAccess`. Scoped plan and apply roles are planned with CI/CD (Phase 10).
- The AWS managed policy `AmazonSSMManagedInstanceCore` lets instances read any SSM parameter; no secrets are kept there.
- The application uses the database master user. A limited database user would be better.
- No automatic secret rotation.
- The database connection is encrypted but the server certificate is not verified (`sslmode=require`).
- Every instance runs migrations at start, with the master user.
- Package versions are whatever is current when the image is built.
- TLS ends at the load balancer; traffic from it to the servers is HTTP inside the VPC.

## Open items
- Monthly budget.

## DNS and TLS
The registrar (Namecheap) delegates only `taskflow.kenedevops.online` to Route 53, so the parent domain's records and email forwarding are untouched. `terraform/bootstrap` owns the zone and a certificate for that name and `*.` under it, so destroying an environment keeps both. Each environment adds an alias record: `dev.taskflow.kenedevops.online` for dev, `taskflow.kenedevops.online` for prod (code ready, prod not deployed).
