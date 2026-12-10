# CloudSentinel: Local EC2 Anomaly Detection and Remediation

CloudSentinel is a LocalStack-based project that responds to an EC2 CPU anomaly by recording an incident and replacing the instance's security groups with a quarantine security group. The Lambda performs the isolation without human intervention after it receives an SNS event.

## Problem

An EC2 instance with sustained high CPU may need investigation. CloudSentinel uses a CloudWatch alarm for CPU utilization above 80% to start an automated incident logging and isolation flow.

## Architecture

```text
[EC2 instance]
       │ CPUUtilization > 80%
       ▼
[CloudWatch alarm]
       ▼
[SNS topic]
       ▼
[Lambda remediation handler] ─────► [DynamoDB incident: OPEN → QUARANTINED]
       │
       └── EC2 ModifyInstanceAttribute: replace SG list
                                      ▼
                         [Quarantine SG: zero ingress]
```

The Lambda replaces the instance's security group list with only the quarantine SG. The incident is first written as `OPEN`, then updated to `QUARANTINED` after successful isolation. If remediation fails, the incident remains `OPEN` and records `remediation_error`.

## Features

- Terraform provisions the local VPC, subnet, routing, EC2 mock instance, IAM roles and policy, security groups, DynamoDB table, SNS topic, Lambda, and CPU alarm.
- Node.js Lambda uses AWS SDK v3 to record incidents and request the security group replacement.
- Jest tests use `aws-sdk-client-mock` to test success and error handling without AWS API calls.
- GitHub Actions runs Jest, `terraform fmt -check`, and `terraform validate` on pushes and pull requests to `main`.
- The Terraform state currently contains 19 managed AWS resources. This count excludes Terraform data sources.

## Quick Start (Git Bash)

### Prerequisites

- Docker Desktop, Node.js 18 or later, npm, Terraform, and the native AWS CLI.
- LocalStack uses port `4566`; ensure that port is available.

### 1. Start LocalStack and install dependencies

```bash
docker compose up -d
npm --prefix lambda install
```

### 2. Provision infrastructure

```bash
terraform -chdir=terraform init
terraform -chdir=terraform apply -auto-approve
```

### 3. Run unit tests

```bash
npm --prefix lambda test
```

### 4. Publish a simulated threat to SNS

LocalStack 3.0.0 cannot force the CloudWatch alarm state with `set-alarm-state`. To exercise the end-to-end remediation path locally, publish a simulated message directly to the SNS topic:

```bash
TOPIC_ARN="$(terraform -chdir=terraform output -raw sns_topic_arn)"
INSTANCE_ID="$(terraform -chdir=terraform output -raw ec2_instance_id)"

aws --endpoint-url=http://localhost:4566 sns publish \
  --topic-arn "$TOPIC_ARN" \
  --message "{\"instance_id\":\"$INSTANCE_ID\",\"threat\":\"Simulated threat: unauthorized port scan\"}"
```

### 5. Check the incident and security groups

```bash
TABLE_NAME="$(terraform -chdir=terraform output -raw incidents_table_name)"
INSTANCE_ID="$(terraform -chdir=terraform output -raw ec2_instance_id)"

aws --endpoint-url=http://localhost:4566 dynamodb scan --table-name "$TABLE_NAME"
aws --endpoint-url=http://localhost:4566 ec2 describe-instances \
  --instance-ids "$INSTANCE_ID" \
  --query 'Reservations[0].Instances[0].SecurityGroups'
```

## LocalStack vs. Real AWS

This project is designed to be portable; it has not yet been applied to a live AWS account. For a live deployment, remove the `endpoints` block in `terraform/providers.tf`, remove `skip_credentials_validation`, `skip_metadata_api_check`, and `skip_requesting_account_id`, and remove the dummy `access_key = "test"` and `secret_key = "test"` settings. Configure real AWS credentials using the normal AWS credential chain. Replace the dummy AMI `ami-12345678` with a valid AMI for the target region. See [docs/real-aws-notes.md](docs/real-aws-notes.md) for the remaining deployment considerations.

## Known Limitations

- LocalStack 3.0.0 Community returns a `ProtocolParserError` for CloudWatch `set-alarm-state`, so local end-to-end validation uses a simulated SNS event published directly to the topic. The alarm definition is a standard CloudWatch metric alarm and is intended to fire in real AWS when its configured threshold is met.
- The EC2 resource is a LocalStack mock instance; it has no real operating system, CloudWatch Agent, or workload producing CPU metrics.
- GuardDuty and EventBridge are not implemented.

## Challenges & Lessons Learned

- **LocalStack image pin:** The `latest` image requires a Pro auth token in this environment. `docker-compose.yml` pins `localstack/localstack:3.0.0`.
- **Port 4566 conflict:** LocalStack needs port `4566`; stop or reconfigure any other service already bound to it before starting the container.
- **`awslocal` path failure:** The wrapper failed in Windows Git Bash with `RuntimeError: Could not determine home directory`. Examples use the native AWS CLI and explicit `--endpoint-url=http://localhost:4566` instead.
- **Unsupported CloudWatch API:** LocalStack 3.0.0 Community cannot execute `cloudwatch set-alarm-state`; direct SNS publishing was used to validate the pipeline.
- **Documentation generation:** A past README edit was corrupted by shell escaping. The cause and prevention lesson are recorded in [docs/learning-log.md](docs/learning-log.md).

## Future Improvements

- Integrate GuardDuty findings via EventBridge to trigger the same remediation pipeline. Because the remediation logic is decoupled behind SNS, that logic would not need to change.
- Add a dead-letter queue for failed Lambda invocations.
- Configure remote Terraform state and state locking for team or production use.
- Add real AWS deployment validation and operational controls before any live use.

## Decisions and Further Notes

- [Architecture decisions](docs/decisions.md)
- [Real AWS deployment notes](docs/real-aws-notes.md)
- [Learning log](docs/learning-log.md)
