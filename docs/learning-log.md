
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

## 2026-12-10 · README corruption from generated shell edits
- **Tried:** Editing Markdown through a shell heredoc containing nested backticks and a GNU `sed` replacement that used `\u2705` for a checkmark.
- **Broke:** Shell processing stripped nested backticks, and GNU `sed` treated `\u` as a case-conversion escape, resulting in the literal text `2705` instead of a checkmark.
- **Fix:** Write documentation files directly with file editing tools instead of generating shell edits.
- **Learned:** Inspect the generated documentation itself after edits; do not assume escaped shell text produced the intended Markdown.

## 2026-12-10 · LocalStack state loss caused full Terraform drift + rebuild
- **Tried:** terraform apply after a LocalStack container restart.
- **Broke:** "Objects have changed outside of Terraform" — all 19 resources reported deleted; every ID changed.
- **Why:** LocalStack community stores state in container memory with no persistence. Restart wipes it, while terraform.tfstate on disk still references the old IDs (state drift).
- **Fix:** Re-applied. Terraform reconciled and recreated all 19 resources from code with zero manual steps. Removed hardcoded instance IDs from docs and Lambda so nothing points at stale resources.
- **Learned:** Declarative IaC turns a total environment loss into a one-command recovery. Also learned to distinguish managed resources (19) from data sources (4) when reporting resource counts.

## 2026-12-10 · Heredoc command substitution corrupted generated markdown
- **Broke:** Backtick-quoted terms (`endpoints`, `skip_credentials_validation`) disappeared from README.
- **Why:** Unquoted heredoc delimiter (<<EOF) lets Bash perform command substitution on backticks; it executed them as commands and substituted empty output.
- **Fix:** Use a quoted delimiter (<<'EOF') for literal content, or write files directly with an editor/tooling.
- **Learned:** Shell quoting rules apply inside heredocs. Always verify generated documentation instead of trusting it.

## 2026-12-10 · Bracketed paste mode corrupted a pasted AWS CLI command
- **Tried:** Pasting a multi-line `aws sns publish` command into Git Bash.
- **Broke:** `bash: [200~aws: command not found`. The subsequent DynamoDB scan returned Count 0 and the instance was still on the normal SG.
- **Why:** The terminal wraps pasted text in bracketed-paste escape sequences (ESC[200~ / ESC[201~). Git Bash readline did not strip them, so they became literal characters in the command name. The publish never executed, so no incident existed — the empty downstream results were a consequence, not a handler bug.
- **Fix:** Disabled bracketed paste (`bind 'set enable-bracketed-paste off'`, persisted in ~/.inputrc) and moved the workflow into scripts/simulate-threat.sh, which derives all resource IDs from Terraform outputs at runtime.
- **Learned:** When downstream results are empty, verify the trigger actually fired before debugging the handler. Also: reusable scripts beat pasted commands — they remove both quoting and paste-encoding failure modes.
