#!/usr/bin/env bash
# Publish a simulated threat to SNS and verify the remediation pipeline.
# Works around LocalStack's unsupported cloudwatch set-alarm-state API.
set -euo pipefail

ENDPOINT="http://localhost:4566"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TF="$ROOT/terraform"

TOPIC=$(terraform -chdir="$TF" output -raw sns_topic_arn)
INSTANCE=$(terraform -chdir="$TF" output -raw ec2_instance_id)
TABLE=$(terraform -chdir="$TF" output -raw incidents_table_name)

echo "Publishing simulated threat for $INSTANCE"
aws --endpoint-url="$ENDPOINT" sns publish \
  --topic-arn "$TOPIC" \
  --message "{\"instance_id\": \"$INSTANCE\", \"threat\": \"Simulated threat: unauthorized port scan\"}"

echo "Waiting for remediation..."
sleep 5

echo "--- Incident log ---"
aws --endpoint-url="$ENDPOINT" dynamodb scan --table-name "$TABLE"

echo "--- Attached security groups ---"
aws --endpoint-url="$ENDPOINT" ec2 describe-instances \
  --instance-ids "$INSTANCE" \
  --query "Reservations[0].Instances[0].SecurityGroups"
