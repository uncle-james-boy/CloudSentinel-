# Architecture Decisions

## LocalStack instead of real AWS

The project uses LocalStack because the developer does not have access to an AWS Free Tier account. It allows the Terraform resources and SNS-to-Lambda workflow to be exercised locally without creating real AWS resources. LocalStack is an emulator, so its behavior is not a substitute for a live AWS deployment test.

## Replace the security group to quarantine

The Lambda replaces the instance's attached security group list with only the quarantine SG. This is a single API operation, can be reversed by attaching the normal SG again, and preserves the instance state for later forensics. Revoking ingress rules individually would require tracking and restoring each rule and could leave some access paths active while updates are in progress.

## SNS between the alarm and Lambda

SNS decouples the CloudWatch alarm from the remediation function. The topic can support additional subscribers in the future while the alarm remains connected to the topic.

## Pin LocalStack to 3.0.0

The repository pins `localstack/localstack:3.0.0` in `docker-compose.yml` because the `latest` image required a Pro auth token in this environment. A fixed image tag also avoids unreviewed changes from a moving `latest` tag.

## Use the native AWS CLI instead of awslocal

The `awslocal` wrapper failed in Windows Git Bash with `RuntimeError: Could not determine home directory`. The native `aws` CLI works with `--endpoint-url=http://localhost:4566`, so examples use that direct endpoint option.
