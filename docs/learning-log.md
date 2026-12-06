
## 2026-12-05 · LocalStack License Activation Failed (Exit Code 55)
- **Tried:** Starting LocalStack with `docker compose up -d` using the `latest` image.
- **Broke:** Container exited immediately with "License activation failed! No credentials were found."
- **Why:** LocalStack recently changed its licensing model, and the `latest` tag now defaults to checking for a Pro auth token.
- **Fix:** Downgraded the Docker image to a stable community version that does not enforce token checks for core features.
- **Learned:** Always pin specific versions of third-party tools in `docker-compose.yml`. Relying on `latest` can introduce unexpected breaking changes or licensing checks that disrupt local development.

## 2026-12-06 · awslocal wrapper fails in Git Bash (Home Directory Error)
- **Tried:** Running `awslocal sns list-topics` in Git Bash (MINGW64) on Windows.
- **Broke:** Python threw a `RuntimeError: Could not determine home directory` and the script crashed.
- **Why:** The `awslocal` Python wrapper struggles to resolve Windows user paths when executed inside the Git Bash environment.
- **Fix:** Bypassed the deprecated wrapper entirely. Used the native `aws` CLI with the `--endpoint-url=http://localhost:4566` flag.
- **Learned:** Relying on third-party wrappers can introduce environment-specific bugs. Using the native AWS CLI with explicit endpoint flags is more robust, universally compatible, and is the industry-standard way to interact with custom or emulated AWS environments.

## 2026-12-06 · Validating auto-remediation with Jest mocks and simulation scripts
- **Tried:** Testing the Lambda handler and CloudWatch alarm integration.
- **Challenge:** Hitting real endpoints (even LocalStack) during unit tests is slow, flaky, and violates the principle of isolated unit testing.
- **Fix:** Implemented `aws-sdk-client-mock` to intercept AWS SDK v3 `send()` calls. Created a `simulate-alarm.sh` bash script to force the CloudWatch alarm state without needing actual CPU load.
- **Learned:** Mocking external dependencies makes tests deterministic and lightning-fast. Simulation scripts are invaluable for "fire drills" to prove event-driven pipelines work end-to-end without manual, multi-step console clicking.
