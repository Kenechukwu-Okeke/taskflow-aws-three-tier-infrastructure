# AWS three-tier infrastructure for TaskFlow

A highly available deployment of [TaskFlow](https://github.com/Kenechukwu-Okeke/taskflow) (React, Express, PostgreSQL) on AWS, built with Terraform, Ansible and Packer.

![Architecture, development: the request path from browser to database, with security groups, secrets and monitoring, plus the bootstrap, image build and release pipeline.](docs/diagrams/architecture-dev.png)

*Architecture, development: the request path from browser to database, with security groups, secrets and monitoring, plus the bootstrap, image build and release pipeline.*

The [architecture page](docs/ARCHITECTURE.md) also has the production diagram.

![TaskFlow board](docs/screenshots/app-board.png)

## What it shows
- HTTPS on a custom domain (`dev.taskflow.kenedevops.online`), certificate and DNS in Terraform.
- Reusable Terraform modules, two environments, remote state with native S3 locking.
- Two Availability Zones, self-healing and CPU-based scaling, Multi-AZ database in prod.
- Images built by Ansible and Packer, rolled out without stopping the app.
- No SSH, no stored cloud keys in CI, secrets kept out of code, state and images.
- Dashboards, alarms, logs, audit trail.
- Tested: instance loss, database failover, restore, and a full rebuild in about 15 minutes.

## Documents
- [Architecture and decisions](docs/ARCHITECTURE.md)
- [Test report](docs/TEST-REPORT.md)
- [Screenshots](docs/SCREENSHOTS.md)
- [Operations guide](docs/OPERATIONS.md): monitoring, releases, rollback, restore, teardown, incident record
- [CI/CD](docs/CICD.md)
- [Security review](docs/SECURITY.md)
- [Dev and prod compared](docs/ENVIRONMENTS.md)
- [Roadmap and status](docs/ROADMAP.md) and [work log](docs/WORKLOG.md)

## Repository layout
| Folder | Contents |
|---|---|
| `terraform/bootstrap` | State bucket, CloudTrail, GitHub roles |
| `terraform/modules` | networking, security, iam, database, load_balancer, compute, monitoring |
| `terraform/environments` | dev and prod |
| `packer`, `ansible` | Server image |

## Deploy
Needs Terraform 1.11 or later, AWS credentials, Ansible, Packer, the Session Manager plugin and a `taskflow` checkout next to this repository. On a new AWS account, change the bucket name in each `backend.tf` and follow the bootstrap note in the architecture document.

```bash
# 1. Alarm address (not committed)
echo 'alarm_email = "you@example.com"' > terraform/environments/dev/secret.auto.tfvars

# DNS and certificate: set app_domain (bootstrap and environments) to a name you
# control, apply terraform/bootstrap, add its app_domain_name_servers output as NS
# records at your registrar, and wait for ACM to show the certificate as issued.

# 2. The image build needs the network and build role first
cd terraform/environments/dev && terraform init
terraform apply -target=module.networking -target=module.security -target=module.iam

# 3. Build the image, then set app_ami_id in variables.tf to its ID
cd ../../../packer && packer init . && packer build .

# 4. Everything else
cd ../terraform/environments/dev && terraform apply
```

Running costs money: NAT gateways, the load balancer, instances and the database bill until `terraform destroy`.

## Limits
See the [security review](docs/SECURITY.md) for the known gaps.
