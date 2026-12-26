# Security review

## Controls in place
- App servers and database in private subnets, without public addresses.
- Security groups allow only internet to load balancer to app to database. No SSH anywhere.
- Session Manager for shell access; IMDSv2 required; EBS, RDS and S3 encrypted.
- Secrets in Secrets Manager; not in Terraform state, images or files on the servers.
- Separate IAM roles for app servers, image builds, CI plan and CI apply.
- CloudTrail with log file validation.

## Checkov
Scan of `terraform/` on 2026-12-26: 223 passed, 46 failed. Two findings were then addressed (abort incomplete uploads; export PostgreSQL logs). The rest are accepted for a portfolio project:

| Finding | Why accepted | What production would do |
|---|---|---|
| Port 80 open; HTTP between load balancer and servers | Port 80 only redirects to HTTPS; the servers are in private subnets | TLS to the targets if required |
| No WAF, no load balancer or S3 access logs, no VPC flow logs | Cost and scope | Enable them |
| AWS-managed keys instead of customer KMS keys (logs, secrets, S3, SNS, CloudTrail) | Cost and key management | Customer keys where policy requires |
| No automatic secret rotation | The app reads secrets only at start | Reload on rotation |
| No RDS IAM authentication, enhanced monitoring or performance insights | Cost and scope | Enable as needed |
| Dev database not Multi-AZ, no deletion protection (variables also scanned at module level) | Intended for dev; prod sets both | No change |
| Security groups "not attached" | Attached through module outputs, which the scan does not follow | No change |
| No S3 replication or event notifications, no CloudTrail SNS or CloudWatch integration | Not needed here | Depends on requirements |
| Wildcard resources in the CI policies | Describe calls require `*`; the rest is limited by region | Narrow further, add a permissions boundary |

## Other known gaps
- Terraform on the workstation uses an IAM user with `AdministratorAccess` and a long-lived key.
- The app uses the database master user, and does not verify the database certificate.
- The API accepts requests from any origin, and has no rate limiting.
