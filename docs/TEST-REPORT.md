# Test report

All tests ran on 2026-12-26 in `us-east-1`. Each measurement is from a single run.

| Test | Method | Result |
|---|---|---|
| State locking | Plan while another apply held the lock | Second run refused |
| Secrets not in state | Searched pulled state for the password and JWT secret | Not found |
| Database not public | TCP connect from a workstation | Blocked |
| Servers not public | Listed instance public addresses | None |
| Database TLS | Connect with and without TLS from an app server | TLS works, unencrypted refused |
| Server role limits | Read prod secret and list EC2 with the dev app role | Denied |
| Image repeatability | Run Ansible twice in one build | Second run `changed=0` |
| Instance failure | Terminate one of two instances | Replaced; healthy again in about 148 s; 4 of 99 requests failed |
| Unhealthy instance | Stop Nginx | Out of service after 82 s; alarm after 196 s |
| Scale out | CPU load on both instances | Alarm after 128 s; 2 to 4 instances after 265 s |
| Rolling release | New image through instance refresh | About 4 min; 154 of 156 requests succeeded, 2 timed out |
| UI release over HTTPS | New image `ami-05741e13de0d8ed7e` through instance refresh, one request per second | About 3 min; 93 of 93 requests succeeded; sign-up, sign-in and 4 browser cases passed |
| Bad release | Image whose API could not start | No errors to users (4 of 388 requests timed out); recovered by hand |
| Database failover (prod) | Forced Multi-AZ failover | About 18 s of disruption; 6 of 76 requests failed |
| Database restore (dev) | Point-in-time restore to a new instance | Available in about 15 min; row counts and newest record matched (6 users, 14 lists, 22 tasks) |
| Environment isolation | Change dev, then plan prod | Prod unchanged |
| Destroy and rebuild (dev) | `terraform destroy`, then `apply` | Destroy 4 min 4 s (72 resources), apply 11 min 7 s, serving 15 min 18 s after the start |
| Application | Browser drag-and-drop test, 4 cases | Passed on dev and prod |
| API | `scripts/api-test.sh` in the app repository | 14 of 14 passed locally |
| App CI | GitHub Actions: build and API test | Passed |
| Infrastructure checks | GitHub Actions: fmt, validate, TFLint, secret scan, Ansible lint | Passed (Checkov reports only) |
| Keyless AWS access | GitHub Actions plan for dev and prod through OIDC | Both passed |
| HTTPS (dev) | `curl` against `dev.taskflow.kenedevops.online` | Valid ACM certificate, TLS 1.3; HTTP answers 301 to HTTPS; database query through the API worked; 4 browser cases passed |
| Approved apply | Manual workflow run for dev | Waited for review, then plan and apply succeeded; app healthy afterwards |

The rebuild used an existing image; building one takes about 16 more minutes. The database is recreated empty.

## Not tested
- HTTPS on prod.
- An apply from GitHub Actions that changes resources (the dev run was expected to change none), or any apply to prod.
- Scale in after load, `auto_rollback`, loss of a whole Availability Zone.
