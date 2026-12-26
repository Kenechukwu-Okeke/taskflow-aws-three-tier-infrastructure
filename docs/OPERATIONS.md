# Operations guide (dev)

Commands assume region `us-east-1`. Terraform commands run in `terraform/environments/dev`.

## Get the address
```bash
terraform output app_url
```

## Monitoring
- Dashboard: CloudWatch, Dashboards, `taskflow-dev`.
- Alarms are emailed through the SNS topic `taskflow-dev-alarms`. The subscription must be confirmed once from the email AWS sends. It has to be confirmed again after the environment is destroyed and recreated.
- The address is set in `secret.auto.tfvars` (not committed): `alarm_email = "you@example.com"`.

| Alarm | Meaning | Look first at |
|---|---|---|
| `no-healthy-targets` | Site is down | Target health, `app` log |
| `unhealthy-targets` | A server fails `/health` | `app` and `nginx-error` logs |
| `server-errors` | More than 10 5xx responses in 5 minutes | `app` log |
| `slow-responses` | Average above 2 s | Database CPU and connections |
| `ec2-cpu-high`, `memory-high`, `disk-high` | Server resources | Dashboard, then `system` log |
| `ec2-status-check` | AWS host or instance fault | Auto Scaling activity |
| `at-max-capacity` | No room to scale further | Traffic, `max_size` |
| `rds-cpu-high`, `rds-storage-low` | Database | RDS console |

## Logs
Log groups `/taskflow/dev/{app,nginx-access,nginx-error,system}`, one stream per instance, kept 7 days.

```bash
aws logs tail /taskflow/dev/app --since 30m --follow
```

## Get a shell on a server
No SSH. Use Session Manager:

```bash
aws ssm start-session --target <instance-id>
sudo systemctl status taskflow nginx amazon-cloudwatch-agent
sudo tail -50 /var/log/taskflow/app.log
```

## Audit trail
CloudTrail trail `taskflow-account` records API activity for all regions into the `taskflow-cloudtrail-*` bucket, kept 90 days.

## Release a new version
Current image: `app_ami_id` in the environment's `variables.tf`.

1. Commit the change in the `taskflow` repository.
2. Build an image: `cd packer && packer build -var app_ref=<commit> .`
3. Wait until the image is available: `aws ec2 wait image-available --image-ids <ami>`
4. **Test one server from it before rolling out** (start it from the launch template with `--image-id`, check `/health`, then terminate it).
5. Set `app_ami_id` in `terraform/environments/dev/variables.tf`, then `terraform plan` and `apply`.
6. Watch: `aws autoscaling describe-instance-refreshes --auto-scaling-group-name taskflow-dev-app`

## Roll back a bad release
The instance refresh keeps old servers until new ones are healthy, so a bad image does not take the site down by itself.

- `auto_rollback` is on, so a refresh that AWS marks as failed rolls back.
- If a refresh is stuck with unhealthy new servers, set `app_ami_id` back to the previous image and apply.

Manual recovery, if Terraform cannot be used:
```bash
aws autoscaling cancel-instance-refresh --auto-scaling-group-name taskflow-dev-app
aws autoscaling update-auto-scaling-group --auto-scaling-group-name taskflow-dev-app \
  --launch-template LaunchTemplateId=<id>,Version=<last good>
aws autoscaling terminate-instance-in-auto-scaling-group --instance-id <bad instance> \
  --should-decrement-desired-capacity   # only while above the minimum
```
Afterwards run `terraform apply` with the correct image so Terraform and AWS agree again.

## Restore the database
Restores create a new instance; the original is left alone.

```bash
aws rds restore-db-instance-to-point-in-time \
  --source-db-instance-identifier taskflow-dev \
  --target-db-instance-identifier taskflow-dev-restore \
  --use-latest-restorable-time \
  --db-subnet-group-name taskflow-dev \
  --vpc-security-group-ids <database security group> --no-publicly-accessible
```
Check the data from an app server, then either point the app at the new instance or delete it. Delete it before `terraform destroy`, which cannot remove the subnet group while it exists.

## Stop paying for dev
```bash
terraform destroy
```
Deletes the database and its data. The images, state bucket and CloudTrail trail remain. `terraform apply` recreates the environment with a new address.

## Incident record

### 2026-12-26: new image failed health checks
- **Effect:** none seen by users. In 388 requests during the update, 4 timed out and none returned an error.
- **Cause:** the service wrote to `/var/log/taskflow/app.log`, but the directory did not exist when systemd opened the file, so the API exited with `status=209/STDOUT`.
- **Why it was not caught:** the image was rolled out without first starting one server from it.
- **Detection:** new targets stayed unhealthy; the `unhealthy-targets` alarm went to ALARM.
- **Recovery:** cancelled the refresh, pointed the group at the previous launch template version, terminated the failed servers. AWS refused `rollback-instance-refresh` for this refresh because it had no desired configuration.
- **Fix:** Ansible creates the directory. The rebuilt image was tested on one server before rollout.
- **Prevention:** step 4 of the release procedure above. Automating that check belongs in CI/CD (Phase 10).
