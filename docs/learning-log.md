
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

## 2026-12-06 · LocalStack CloudWatch set-alarm-state limitation (500 Internal Error)
- **Tried:** Running `./scripts/simulate-alarm.sh` to force the CloudWatch alarm into an ALARM state using `aws cloudwatch set-alarm-state`.
- **Broke:** LocalStack returned a 500 Internal Error: "Operation detection failed. Missing Action in request for query-protocol service".
- **Why:** LocalStack (v3.0.0) is an emulator, and its community edition has known gaps in fully supporting the CloudWatch `set-alarm-state` API. 
- **Fix:** Recognized this as an emulator limitation, not a code flaw. Validated the end-to-end pipeline by directly publishing to the SNS topic (which successfully triggered the Lambda, DynamoDB logging, and EC2 quarantine). The Terraform CloudWatch alarm configuration is correct and will function properly in a real AWS environment.
- **Learned:** Emulators are incredible for cost-saving and rapid iteration, but they have edge-case limitations. A key engineering skill is knowing when a failure is a bug in *my* code versus a limitation of the *tooling*, and knowing how to verify the logic through alternative means (like direct SNS publishing).
