# Screenshots

Taken on 2026-12-26 from the dev environment.

## Application

### Sign in

![Sign in](screenshots/app-login.png)

### Sign up

![Sign up](screenshots/app-register.png)

### Board

![Board](screenshots/app-board.png)

## CI/CD

### Application CI

![Application CI](screenshots/ci-app.png)

### Infrastructure checks (the red annotations are Checkov findings, which report only)

![Infrastructure checks (the red annotations are Checkov findings, which report only)](screenshots/ci-checks.png)

### Plan for dev and prod

![Plan for dev and prod](screenshots/ci-plan.png)

### Approval before apply

![Approval before apply](screenshots/ci-approval.png)

### Approved apply

![Approved apply](screenshots/ci-apply.png)

## CloudWatch graphs (exported through the API, 12 hours)

### Instances: scaling to 4, rebuild and releases

![Instances: scaling to 4, rebuild and releases](screenshots/dashboard-desired-and-in-service-instances.png)

### Server CPU: load test

![Server CPU: load test](screenshots/dashboard-server-cpu.png)

### Load balancer targets

![Load balancer targets](screenshots/dashboard-healthy-and-unhealthy-targets.png)

### Requests

![Requests](screenshots/dashboard-requests.png)

### Response time

![Response time](screenshots/dashboard-response-time-s.png)

### Server memory and disk

![Server memory and disk](screenshots/dashboard-server-memory-and-disk.png)

### Database CPU

![Database CPU](screenshots/dashboard-database-cpu.png)

### Database connections

![Database connections](screenshots/dashboard-database-connections.png)

### Database free storage

![Database free storage](screenshots/dashboard-database-free-storage-bytes.png)
