# AWS three-tier infrastructure for TaskFlow

Terraform, Ansible and Packer code that runs [TaskFlow](https://github.com/Kenechukwu-Okeke/taskflow) on AWS. Work in progress.

- [Architecture](docs/ARCHITECTURE.md)
- [Roadmap and status](docs/ROADMAP.md)
- [Dev and prod compared](docs/ENVIRONMENTS.md)
- [Operations guide](docs/OPERATIONS.md): monitoring, releases, rollback, teardown
- [Work log](docs/WORKLOG.md)

## Build the application image
Needs the `dev` environment applied, Ansible, Packer, the Session Manager plugin, and a `taskflow` checkout next to this repository.

```bash
cd packer
packer init .
packer build -var app_ref=<commit> .
```

## Use
Requires Terraform 1.10 or later and AWS credentials.

```bash
cd terraform/environments/dev
terraform init
terraform plan
```

The NAT Gateway and database in `dev` bill until you run `terraform destroy` there, which also deletes the dev data. The state bucket in `terraform/bootstrap` is separate and stays.
