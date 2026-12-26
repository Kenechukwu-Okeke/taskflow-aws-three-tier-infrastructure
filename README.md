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

The NAT Gateway in `dev` bills until you run `terraform destroy` there. The state bucket in `terraform/bootstrap` is separate and stays.
