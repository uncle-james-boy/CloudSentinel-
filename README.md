# ☁️ CloudSentinel: Automated EC2 Threat Detection & Remediation

> **An event-driven, serverless auto-remediation system that detects EC2 anomalies and isolates compromised instances without human intervention.**

## 🎯 Problem Statement
When an EC2 instance exhibits anomalous behavior (e.g., CPU spikes, GuardDuty findings), manual intervention is too slow, increasing the "blast radius" of a potential breach. This project automates the incident response lifecycle: detection, logging, and isolation.

## 🏗️ Architecture
```
[EC2 Instance] --> (CPU > 80% / GuardDuty Finding)
      │
      ▼
[CloudWatch Alarm / EventBridge] 
      │
      ▼
[SNS Topic] (Decoupled Messaging)
      │
      ▼
[Lambda (Node.js)] ──► [DynamoDB] (Logs Incident as 'OPEN' then 'QUARANTINED')
      │
      ▼
[EC2 API] (Modifies Instance Attribute to swap Security Group to 'Quarantine SG')
```

## 🛠️ Tech Stack & Why
- **Terraform:** Infrastructure as Code (IaC) for reproducible, version-controlled provisioning.
- **LocalStack + Docker:** Local-first development to iterate rapidly with **zero AWS cloud spend**.
- **Node.js + AWS SDK v3:** Lightweight, modern Lambda runtime for event parsing and API calls.
- **DynamoDB:** Serverless, high-speed NoSQL database for immutable incident audit logs.
- **Jest + aws-sdk-client-mock:** Deterministic unit testing without relying on flaky network calls.

## 🚀 Quick Start (Local Development)

### Prerequisites
- Docker Desktop installed and running.
- Node.js (v18+) and npm installed.
- Terraform installed.

### 1. Start LocalStack
```bash
docker compose up -d
```

### 2. Install Lambda Dependencies
```bash
cd lambda && npm install && cd ..
```

### 3. Provision Infrastructure
```bash
cd terraform
terraform init
terraform apply -auto-approve
```

### 4. Run Unit Tests
```bash
cd ../lambda
npm test
```

### 5. Simulate an Incident
Publish a mock threat directly to the SNS topic to trigger the remediation pipeline:
```bash
aws --endpoint-url=http://localhost:4566 sns publish \
  --topic-arn arn:aws:sns:us-east-1:000000000000:cloudsentinel-alerts-topic \
  --message '{"instance_id": "i-587edf07de1e3d8ff", "threat": "GuardDuty Finding: Unauthorized Port Scan"}'
```

### 6. Verify Remediation
Check that the incident was logged and the EC2 instance was moved to the quarantine security group:
```bash
aws --endpoint-url=http://localhost:4566 dynamodb scan --table-name cloudsentinel-incidents
aws --endpoint-url=http://localhost:4566 ec2 describe-instances --instance-ids i-587edf07de1e3d8ff --query "Reservations[0].Instances[0].SecurityGroups"
```

## 🧠 Challenges & Lessons Learned
*(See `docs/learning-log.md` for raw, real-time debugging notes)*
- **LocalStack Licensing Quirks:** The `latest` Docker image enforces Pro license checks. Pinned to `v3.0.0` for stable, free community features.
- **Git Bash Path Resolution:** The deprecated `awslocal` wrapper failed in Windows MINGW64 due to home directory path translation. Pivoted to the native `aws` CLI with explicit `--endpoint-url` flags, which is the industry-standard approach.
- **Emulator Limitations:** LocalStack's CloudWatch `set-alarm-state` API has known gaps. Validated the pipeline logic via direct SNS publishing instead, proving the architecture works while documenting the tooling limitation.

## 🔄 LocalStack vs. Real AWS
This codebase is **100% portable**. To deploy to a real AWS account:
1. Remove the  block and  flags from `terraform/providers.tf`.
2. Configure standard AWS credentials (`aws configure`).
3. Run `terraform apply`. The exact same code provisions real AWS resources.

## 📈 Future Improvements
- Add a Dead Letter Queue (DLQ) to the SNS/Lambda integration for failed remediation attempts.
- Implement Terraform remote state management using an S3 backend and DynamoDB state locking.
- 2705 Added a GitHub Actions CI/CD workflow to automatically run Jest tests and `terraform fmt/validate` on every push and pull request.
