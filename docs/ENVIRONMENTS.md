# Development and production

Both use the same modules in `terraform/modules`, with their own root in `terraform/environments/` and their own state key.

| Setting | dev | prod |
|---|---|---|
| NAT Gateways | 1 | 1 per zone |
| RDS | `db.t4g.micro`, single zone | `db.t4g.micro`, Multi-AZ |
| Database backups | 1 day | 7 days |
| Database deletion protection | Off | On |
| Final snapshot on delete | Skipped | Required (`taskflow-prod-final`) |
| Deleted secrets recoverable | Immediately removed | 30 days |
| Load balancer deletion protection | Off | On |
| EC2 detailed monitoring | Off | On |
| Log retention | 7 days | 30 days |
| Instances | 2 to 4 `t3.micro` | 2 to 4 `t3.micro` |
| Application image | same AMI | same AMI |

Both serve HTTPS and redirect HTTP: dev at `dev.taskflow.kenedevops.online`, prod at `taskflow.kenedevops.online` when deployed. Prod was tested before HTTPS was added.

## Removing prod
Deletion protection has to be turned off first, on purpose:

1. In `terraform/environments/prod/main.tf`, set both `deletion_protection` values to `false` and apply.
2. `terraform destroy`.

The final database snapshot remains and has a storage cost. Before rebuilding: the secret names stay reserved for 30 days (restore them or delete them immediately with `aws secretsmanager delete-secret --force-delete-without-recovery`), and the old final snapshot must be renamed or deleted before prod can be destroyed again.
