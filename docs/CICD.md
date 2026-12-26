# CI/CD

## Workflows
| Workflow | Repository | Runs | Does |
|---|---|---|---|
| `checks` | infrastructure | push to `main`, pull requests | Terraform format, validate, TFLint; Checkov (report only); secret scan; Ansible syntax and lint |
| `terraform` | infrastructure | changes under `terraform/` | Plans dev and prod |
| `terraform` (manual) | infrastructure | "Run workflow" on `main` | Plans and applies the chosen environment, after approval |
| `ci` | taskflow | push, pull requests | Build and API tests against PostgreSQL |

Images are still built with Packer from a workstation.

## AWS access
GitHub signs in with OIDC, so no AWS keys are stored in GitHub. The roles are in `terraform/bootstrap/cicd.tf`.

| Role | Who can use it | Can |
|---|---|---|
| `taskflow-gha-plan` | pull requests and `main` of this repository | Read resources, state and the project's secrets; take the state lock |
| `taskflow-gha-apply-dev` | jobs in the `dev` GitHub environment | Change dev |
| `taskflow-gha-apply-prod` | jobs in the `prod` GitHub environment | Change prod |

Pull requests from forks get no AWS access.

## One-time setup in GitHub
In the infrastructure repository:

1. **Settings, Secrets and variables, Actions:** add `AWS_ACCOUNT_ID` (12 digits) and `ALARM_EMAIL`.
2. **Settings, Environments:** create `dev` and `prod`.
3. On `prod` (and `dev` if wanted), add yourself under **Required reviewers**, and limit deployment branches to `main`.

Do step 3 before running an apply. Without reviewers, nothing asks for approval.

## Limits
- Apply roles have wide network and compute rights in the region, shared between environments. IAM, secrets and state writes are limited to their environment.
- An apply role can write inline policies on its environment's roles, so it could grant those roles more than they have. A permissions boundary would close this.
- The plan role can read the project's secrets, because Terraform reads the database password while planning. Only people with write access to the repository can run it.
