# AWS three-tier infrastructure for TaskFlow

Terraform, Ansible and Packer code that runs [TaskFlow](https://github.com/Kenechukwu-Okeke/taskflow) on AWS. Work in progress.

- [Architecture](docs/ARCHITECTURE.md)
- [Roadmap and status](docs/ROADMAP.md)
- [Work log](docs/WORKLOG.md)

## Use
Requires Terraform 1.10 or later and AWS credentials.

```bash
cd terraform/environments/dev
terraform init
terraform plan
```

The NAT Gateway and database in `dev` bill until you run `terraform destroy` there, which also deletes the dev data. The state bucket in `terraform/bootstrap` is separate and stays.
