# Work log

One entry per action: what was done, why, and how it was checked. Source for the final documentation.

## 2026-12-25: Phase 0

- **Graphify installed** (`uv tool install graphifyy`, `graphify install`), version 0.9.133.
- **Knowledge graph built** for the app: 247 nodes, 394 edges, 16 clusters, in `graphify-out/` (not committed). `database.sql` is not in it (SQL parser not installed).
- **App reviewed.** It is Node/Express, React/Vite and Prisma/PostgreSQL. Found: no health route; `prisma/migrations/` is ignored; `database.sql` disagrees with the Prisma schema; `PATCH /api/tasks/:id` writes the raw request body; README claims real-time updates that the code does not have.
- **Folder structure created** for Terraform, Packer, Ansible, docs and workflows. Terraform and Packer ignore rules added to `.gitignore`.
- **AWS CLI checked:** works, region `us-east-1`, using a long-lived IAM user key (to review).
- **Documents created:** `ROADMAP.md`, `ARCHITECTURE.md`, this log, and `CLAUDE.md`.
- **Graph updated** (`graphify update .`): 274 nodes, 419 edges, 15 clusters. Code only; the new documents need `/graphify . --update`.
- **Ansible (core 2.19.15) and Packer 1.16.3 installed** for the user only; Packer checksum verified. Session Manager plugin still to install (needs sudo).
- **Session Manager plugin installed** (1.2.936.0), verified. AWS CLI still signs in as `Terraform_User`.

## 2026-12-25: Phase 1, application readiness

- **Health routes added:** `/health` (no database, for the load balancer) and `/health/db`.
- **Security fix:** `PATCH /api/tasks/:id` now validates the body and only moves a task to a list owned by the same user.
- **First Prisma migration** created (`prisma/migrations/`), no longer ignored by git.
- **Production build:** added `npm run build:server` and `npm start`.
- **Removed `database.sql`** (disagreed with the Prisma schema; still in git history).
- **README:** removed the real-time updates claim; setup now uses `prisma migrate dev`.
- **Verified** against PostgreSQL 16 in Docker with the built server: 11 of 11 checks passed (health with database up and down, partial updates, moving tasks, cross-user access, invalid input). Frontend and server builds succeeded. The browser UI was not tested.
- **Note for Phase 6:** `prisma` is a development dependency, so the image build or migration step must include it.
- **Found, not fixed (from reading code, not tested):** dragging a task to another list may not be saved, and reordering does not renumber the other tasks.

## 2026-12-26: Phase 2, remote state

- **Decision:** keep using the `Terraform_User` IAM user (recorded as a known gap).
- **State bucket created** with Terraform (`terraform/bootstrap/`): `taskflow-tfstate-2271f8a5`. The first apply was interrupted; the state and bucket were checked, and a second apply added the one missing resource (lifecycle rule).
- **Verified with the AWS CLI:** versioning enabled, AES256 encryption, all public access blocked, `BucketOwnerEnforced`, TLS-only policy, old versions expire after 90 days.
- **Bootstrap state migrated** into the bucket. `dev` and `prod` initialised with their own state keys.
- **Locking tested** with a temporary configuration: while one apply held the `.tflock` object, a second run failed with `Error acquiring the state lock`. Test objects deleted.

## 2026-12-26: Phase 3, networking (dev)

- **Module written:** `terraform/modules/networking` (VPC, 6 subnets, Internet Gateway, NAT, route tables, outputs; default security group emptied).
- **Applied to dev:** 24 resources, one NAT Gateway. A following plan showed no changes.
- **Routes verified with the AWS CLI:** public to the Internet Gateway, both app tables to the NAT Gateway, database table with local route only.
- **Outbound test:** a temporary `t3.micro` in a private app subnet reached the internet from the NAT Gateway's IP. Instance and its security group removed.
- **Not tested separately:** a public test instance (the NAT path already uses the public route to the Internet Gateway).
- **Running cost:** the NAT Gateway bills until destroyed (`terraform destroy` in `terraform/environments/dev`).

## 2026-12-26: Phase 4, security and IAM (dev)

- **Modules written:** `terraform/modules/security` (ALB, app, database security groups) and `terraform/modules/iam` (app and Packer build roles).
- **Applied to dev:** 16 resources. A following plan showed no changes.
- **Rules verified with the AWS CLI:** internet to ALB on 80, ALB to app on 80, app to database on 5432, app out on 443. No port 22.
- **Tested with a temporary instance** (app role, app security group, then removed): registered with Session Manager; may read dev secrets; prod secrets and EC2 listing denied; HTTPS out works; HTTP out blocked.
- **Found:** `Terraform_User` has `AdministratorAccess` (recorded as a known gap).
- **Still to test when they exist:** ALB to app, app to database, and blocked access from the internet (Phases 5 and 7).

## 2026-12-26: Repositories split

- **Decision:** application source and infrastructure live in separate repositories.
- **Created `taskflow-aws-three-tier-infrastructure`** (local folder `aws-three-tier-infrastructure`) with the Terraform, Ansible, Packer, workflow and documentation files and their commit history. Earlier entries that mention `graphify-out/` or app files refer to the `taskflow` repository.
- **Verified:** `terraform plan` from the new location showed no changes for bootstrap, dev and prod.
- **Removed the infrastructure files from `taskflow`** with a normal commit (history not rewritten).

## 2026-12-26: Phase 5, database and secrets (dev)

- **Module written:** `terraform/modules/database` (subnet group, PostgreSQL instance, database and JWT secrets).
- **Applied to dev:** 6 resources. A following plan showed no changes.
- **Verified:** status available, not public, encrypted, single zone, 1 day of backups, PostgreSQL 16.13.
- **Secrets:** neither the database password nor the JWT secret appears in the Terraform state.
- **Isolation:** the endpoint resolves to a private address and port 5432 is not reachable from the workstation.
- **Connectivity** from a temporary app server (app role and security group, then removed): read the secret, connected over TLS, unencrypted connection refused.
- **Running cost:** the database bills until destroyed. Dev data is lost on destroy (no final snapshot).
- **Not yet done:** database tables (migration in Phase 6); backup restore test (Phase 11).

## 2026-12-26: Drag and drop fix (app repository)

- **Reproduced** in Chrome with a `playwright-core` script against a local server and PostgreSQL: all four cases failed (moves between lists were not saved; reordering updated only the dragged task).
- **Fixed** in `Dashboard.tsx` and `useTaskLists.ts`: on drop, every task whose list or position changed is saved; a cancelled drag is undone.
- **Verified:** the same four cases pass, including after a page reload.
- **Limit:** positions are saved with one request per task, not in one transaction.

## 2026-12-26: Phase 6, Ansible and Packer

- **Written:** Ansible roles `common`, `webserver`, `application`; `packer/app.pkr.hcl`; a Packer security group (outbound HTTPS only, applied to dev).
- **Built** image `ami-008b040fead127a1b` from app commit `482be96` (about 16 minutes).
- **Idempotency:** first Ansible run `changed=15`, second run `changed=0`, `failed=0`.
- **Tested a server started from the image** (then removed): Nginx and TaskFlow active; health and database health 200; frontend and client routes served; register, list and task saved in RDS; runs as `taskflow`; no secrets found in `/etc` or `/opt/taskflow`.
- **Migration** `20261225192138_init` applied to the dev database on first boot.
- **After a reboot** the same checks passed.
- **Note:** test accounts remain in the dev database. The image's snapshot has a small storage cost; old images need deregistering.

## 2026-12-26: Phase 7, load balancer and Auto Scaling (dev)

- **Modules written:** `terraform/modules/load_balancer` (optional HTTPS) and `terraform/modules/compute` (launch template, Auto Scaling Group, CPU scaling policy).
- **Applied to dev:** 6 resources; two healthy targets in two zones.
- **Verified:** `/health` 200 through the load balancer; the four browser drag-and-drop cases pass against it; instances have no public IP.
- **Failure test 1** (terminate an instance, one request per second): replaced automatically, two healthy targets after 144 s, 10 of 79 requests failed.
- **Change:** health check interval 15 s to 5 s, timeout 3 s, unhealthy threshold 3 to 2.
- **Failure test 2:** two healthy targets after 148 s, 4 of 99 requests failed, between 3 s and 11 s after termination. One run of each.
- **Not yet tested:** scaling out under load, instance refresh with a new image, HTTPS.
- **Open to the internet over HTTP:** anyone can register. Use test data only.

## 2026-12-26: Phase 8, monitoring and backups (dev)

- **Written:** `terraform/modules/monitoring` (SNS, 4 log groups, 11 alarms, dashboard with 9 widgets), `terraform/bootstrap/cloudtrail.tf`, CloudWatch agent and rsyslog in the `common` role, application log file and rotation.
- **Alert address** kept in `secret.auto.tfvars`, ignored by git. Subscription confirmed (the first one showed as deleted, so it was sent again).
- **CloudTrail** applied first (6 resources); logging confirmed.
- **First image with logging (`ami-0d27b0c44e649bddc`) failed:** API could not open its log file. Rolled back by hand with no errors to users. See the incident record in `OPERATIONS.md`.
- **Fixed image `ami-0cc44ea6dc7c33bf0`:** Ansible `changed=0` on the second run; tested on one server (services active, health and database 200, no restarts, all four logs arriving) before rollout.
- **Rolling update:** succeeded in about 4 minutes; 154 of 156 requests returned 200, 2 timed out.
- **Metrics and logs:** memory and disk metrics by Auto Scaling Group; events in all four log groups.
- **CPU load test:** `ec2-cpu-high` in ALARM after 128 s; scaled from 2 to 4 instances after 265 s.
- **Unhealthy server test** (Nginx stopped): out of service after 82 s; `unhealthy-targets` in ALARM after 196 s.
- **Notifications:** alarm actions to SNS succeeded.
- **Not yet done:** database restore test (Phase 11); dashboard not reviewed visually.

## 2026-12-26: Phase 9, production configuration (not deployed)

- **Written:** `terraform/environments/prod` using the same modules as dev, with its own state key.
- **Differences from dev:** NAT Gateway per zone; Multi-AZ RDS; 7 days of backups; deletion protection (database and load balancer); final snapshot; 30-day secret recovery; detailed monitoring; 30-day log retention.
- **Planned:** 74 resources to add, none to change or destroy.
- **Not applied:** the apply was stopped by the coding assistant's permission check and waits for approval.
- **Note:** after a destroy, prod secrets keep their names for 30 days and the final snapshot name `taskflow-prod-final` stays in use, which affects an immediate rebuild.

## 2026-12-26: Phase 10, static checks (not yet run on GitHub)

- **Written:** `.github/workflows/checks.yml`: Terraform format, validate and TFLint; Checkov (report only); secret scan; Ansible syntax check. No AWS access.
- **Checked locally:** YAML parses; format, validate and Ansible syntax pass. TFLint, Checkov and the secret scan have not been run.
- **Remaining:** OIDC trust, plan and apply roles, approval gate, Ansible lint.

## 2026-12-26: Phase 9, production deployed

- **Approved by the project owner**, then applied: 74 resources added, none changed or destroyed. A following plan showed no changes.
- **Settings verified with the AWS CLI:** Multi-AZ, not public, encrypted, 7 days of backups, database and load balancer deletion protection, 2 NAT Gateways, healthy servers in both zones.
- **Application:** `/health` 200 and the four browser drag-and-drop cases pass. The first browser run stopped with a local `ERR_NETWORK_CHANGED`; the rerun passed.
- **Separate state:** one state object each for bootstrap, dev and prod.
- **Isolation:** changed dev log retention to 14 days (4 resources changed). The prod plan showed no changes and prod retention stayed at 30. Dev was then set back to 7.
- **Open:** the prod alarm email subscription is not yet confirmed.

## 2026-12-26: Phase 11, database failover (prod)

- **Test:** `aws rds reboot-db-instance --force-failover`, one login request per second.
- **Result:** primary moved from us-east-1b to us-east-1a. 6 of 76 requests failed (3 timeouts, 3 HTTP 400) between 4 s and 22 s after the request. RDS events: started 14:21:32, completed 14:22:17 UTC.
- **Servers** stayed healthy, because `/health` does not query the database.
- **Found:** the API answers 400 "Invalid input data" when the database is unavailable; it should return 503.

## 2026-12-26: Production removed

- **Approved by the project owner.** Deletion protection turned off (2 resources changed; Terraform also listed the launch template and group because of `depends_on`), then 74 resources destroyed. Protection settings restored in the code. Final snapshot `taskflow-prod-final` kept.
- **Fixed afterwards:** the compute module takes the region as a variable, so database changes no longer show the launch template as changed.

## 2026-12-26: App fixes and CI (app repository)

- API answers 503 instead of 400 or 500 when the database is unavailable.
- Added `scripts/api-test.sh` (14 of 14 passed locally, including with the database stopped) and `.github/workflows/ci.yml`.
- Image `ami-0faeaea533662ba99` built from commit `5b36be1` and tested on one server.

## 2026-12-26: Phase 10, deployment roles

- **Found:** the repository was created after 15 July 2026, so GitHub's token subject includes owner and repository IDs; the trust policies use that form.
- **Applied:** GitHub OIDC provider, plan role, apply roles for dev and prod (7 resources).
- **Written:** `.github/workflows/terraform.yml`; `ansible-lint` added to `checks.yml`; alarm address marked sensitive.
- **Checked locally:** TFLint and ansible-lint pass (three rules skipped, with reasons in `.ansible-lint`); Checkov 223 passed, 46 failed, reviewed in `SECURITY.md`. Added upload cleanup to both buckets and PostgreSQL log export.
- **Not run:** none of the workflows has run on GitHub.

## 2026-12-26: Phase 11, restore and rebuild (dev)

- **Restore:** point-in-time restore available after about 888 s; original and restored both had 6 users, 14 lists, 22 tasks and the same newest user. Restored instance deleted.
- **Rebuild:** destroy 244 s (72 resources), apply 667 s, `/health` 200 918 s after the start; browser tests passed; a following plan showed no changes.

## 2026-12-26: First GitHub workflow runs

- **Passed:** app CI; Terraform fmt, validate and TFLint.
- **Failed, fixed:** `ansible-lint` could not resolve `community.general` in its own `pipx` environment, so it is now installed into the Ansible one. The gitleaks action errored (exit 1) on the pushed range; it is replaced with a full-history scan. Both checked locally, not yet on GitHub.
- **Failed, open:** plan for dev and prod: "Request ARN is invalid" when assuming the role. Likely the `AWS_ACCOUNT_ID` secret is missing or not the bare 12 digits.

## 2026-12-26: Workflows pass on GitHub

- After the repository secrets were added and the `terraform` run repeated, plan passed for dev and prod through OIDC. The `checks` run with the fixes passed (Terraform, secret scan, Ansible lint); app CI passed.
- **Not run:** apply from GitHub, which first needs `dev` and `prod` environments with required reviewers.

## 2026-12-26: Approval gate and apply from GitHub

- **Set by the project owner:** `dev` and `prod` environments with a required reviewer, administrator bypass off (read back through the GitHub API).
- **Run:** `terraform` workflow for dev waited for review; after approval, plan and apply succeeded. (The `/health/db` 200 recorded here was invalid: see the correction below.) A local plan just before showed no changes.

## 2026-12-26: Domain, zone and certificate

- **Decided by the project owner:** use `kenedevops.online` (Namecheap); `taskflow.` for prod, `dev.taskflow.` for dev. Only the `taskflow` subdomain is delegated to Route 53, so the domain's email forwarding is untouched.
- **Applied (bootstrap):** Route 53 zone, ACM certificate with validation record, and DNS/certificate permissions for the GitHub roles (4 added, 3 changed).
- **Found:** `taskflow.kenedevops.online` still had a CNAME to a Kubernetes load balancer that no longer resolves. It must be removed before the `NS` records are added.
- **Waiting:** `NS` records at Namecheap; the certificate is issued after that.

## 2026-12-26: HTTPS on dev

- **Done:** `NS` records added at Namecheap; certificate issued. Applied to dev: port 443, HTTPS listener, HTTP redirect, alias record (3 added, 1 changed). Prod code changed the same way and validated, not applied.
- **Verified:** certificate matches, TLS 1.3, HTTP answers 301, login with an unknown user returns 401 (so the database was queried), four browser drag-and-drop cases pass.
- **Correction:** Nginx forwards only `/health` and `/api/`. A public `/health/db` returns the web page with 200, so the database check reported after the GitHub apply proved nothing. Check the database through the API, or `localhost:5000/health/db` on a server.

## 2026-12-26: Redesigned app released to dev

- **App:** handwritten logo and new sign-in, sign-up and header design, merged by the project owner (`d4350eb`, CI passed).
- **Image:** `ami-05741e13de0d8ed7e`; second Ansible run `changed=0`; one-server test passed (services, database, no restarts, four log streams).
- **Rollout:** instance refresh successful, 93 of 93 requests returned 200; sign-up and sign-in through the page and four drag-and-drop cases passed.
- **Screenshots:** app pages, public GitHub runs and CloudWatch graphs saved in `docs/screenshots/`. AWS console pages are still to be taken by the owner.

## 2026-12-26: Full implementation guide written as Markdown

- Written for pasting into Notion, in `../notion-docs/` (outside both repositories): `infrastructure.md` and `main-application.md`, with numbered screenshot captions.
- Not verified: the from-zero runbook on a new AWS account.
- Added a public teaching edition in the same folder: `Junior Devops Copy-infra.md` and `Junior Devops Copy-Application.md`. Snippets cut from the repositories; domain, state bucket and image IDs replaced with placeholders.
- Added AWS console, GitHub, Namecheap and browser screenshots (from the project owner) to `docs/screenshots/`, with identifiers blacked out; `docs/screenshots/public/` also hides the domain. Placed them in the guides.

## 2026-12-26: Teardown

- `dev` was already destroyed (state empty, no resources in AWS).
- On the owner's request deleted everything billed: `taskflow-prod-final` snapshot, 5 AMIs and their snapshots, CloudTrail trail and log bucket, state bucket (all versions), Route 53 zone, empty log groups.
- Kept (free): ACM certificate, GitHub OIDC provider and `taskflow-gha-*` roles (their policies are removed). Recorded in the local, untracked `terraform/bootstrap/terraform.tfstate`.
- Rebuilding starts from step 3 of the runbook (bootstrap without `backend.tf`); the new bucket name and name servers will differ. The `terraform` workflow fails until then.
- Added application screenshots: local board, new task and API tests (from the owner), and the original sign-in page (captured from commit `5297198`). Placed in both application guides, then the drag-and-drop result.

## 2026-12-29: Removed Claude co-author lines from history

- **What:** rewrote commit messages in both repositories to drop the `Co-Authored-By: Claude` lines, and force-pushed (the owner ran the push).
- **Why:** the owner wants Claude removed as a contributor.
- **Checked:** infrastructure `main` and app `main`, `ui-refresh` and `aws-infrastructure` have no such lines, with the same file trees and commit counts as before; GitHub's contributor lists no longer include Claude; app `ci` passed on all three branches. Commit IDs quoted in the documents were updated. Closed pull requests on GitHub still refer to the old commits.

## 2026-12-31: Architecture diagrams

- **What:** added the owner's development and production diagrams to `docs/diagrams/`, in place of the Mermaid drawings in the README, `ARCHITECTURE.md` and the guides. `docs/diagrams/public/` hides the domain.
- **Checked:** names, sizes, ports, rules, alarms and workflow steps compared with the Terraform, Packer and workflow files.
- **Note:** the prod diagram shows the design in code. The prod default `app_ami_id` is still an older image.

## 2026-12-31: Fuller development diagram

- **What:** replaced `architecture-dev.png` (and its public copy) with the owner's new version, which also shows bootstrap, image build and CI/CD, and updated its captions.
- **Checked:** the public copy shows `example.com` in place of the domain.

## 2026-12-31: Correction on the Claude contributor entry

- **Found:** the repository page on GitHub still lists Claude under Contributors. The 2026-12-29 entry was wrong on this: it checked only GitHub's contributors API, not the page.
- **Checked:** no commit on any branch has a Claude co-author line, and the API lists only the owner. The likely cause is a sidebar GitHub has not recalculated.

## 2026-12-31: Combined infrastructure guide

- **What:** merged the two infrastructure guides into `../notion-docs/final/` (full and public editions), with each file explained in pieces, and added 12 small draw.io diagrams in `docs/diagrams/segments/`.
- **Checked:** every line of the main guide is in the result; each explanation was matched to its code; the public edition has no domain, state bucket, image ID or name server; local image links resolve.

## 2026-12-31: Mermaid blocks replaced with images

- **What:** redrew the nine Mermaid diagrams in the infrastructure documents (`../notion-docs/`) with draw.io, in `docs/diagrams/flows/`.
- **Why:** so they look like the architecture diagrams and show in places that do not render Mermaid.
- **Checked:** rendered each one and compared it with its Mermaid source; no Mermaid block is left; every new image link points to a file that exists.

## 2026-12-31: Article edition of the infrastructure guide

- **What:** made `../notion-docs/final/Infrastructure-Article.md` and `-Public.md`, the combined guide rearranged into the structure of the author's published AWS article.
- **Why:** to publish and present it in that format. The earlier guides are unchanged.
- **Checked:** every code block is the same as in the combined guide; the only reworded lines are the opening, cross references and the limits list; preview image links resolve; the public edition has no domain, image ID or name server, and no private presentation notes.

## 2026-12-31: Article split into a series

- **What:** split the public article edition into four parts in `../notion-docs/final/series/`.
- **Why:** it is too long for one post.
- **Checked:** the four bodies joined equal the article after the title; preview image links resolve.

## 2027-01-01: Overview page for the article series

- **What:** added `../notion-docs/final/series/part-0-overview.md`.
- **Why:** a front page for readers before Part 1.
- **Checked:** statements taken from the article; the diagram link resolves.

## 2027-01-01: Cover image for the article series

- **What:** drew `docs/diagrams/cover.drawio` and `cover.png` (1600x840).
- **Why:** cover for the series on Hashnode.
- **Checked:** looked over the rendered image.
