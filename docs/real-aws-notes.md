# Real AWS Deployment Notes

CloudSentinel has only been applied to LocalStack. These changes and checks are needed before any live AWS deployment:

- Remove the `endpoints` block from `terraform/providers.tf`.
- Remove `skip_credentials_validation`, `skip_metadata_api_check`, and `skip_requesting_account_id` from the AWS provider configuration.
- Remove the dummy `access_key = "test"` and `secret_key = "test"`; use an AWS credential profile or the deployment environment's IAM role.
- Replace `ami-12345678` with a valid AMI ID for the target region.
- Implement and validate GuardDuty findings delivered through EventBridge. The current remediation function is invoked via SNS; the additional event integration must be designed to feed the existing SNS path or otherwise invoke the remediation flow.
- Configure remote Terraform state, such as an S3 backend with appropriate locking, before shared or production use.
- Add a dead-letter queue and review retry, alerting, IAM, and recovery behavior for failed remediation.
- Validate the full deployment and response behavior in an AWS account before relying on it. LocalStack's mocked EC2 instance has no real operating system or CPU workload.
