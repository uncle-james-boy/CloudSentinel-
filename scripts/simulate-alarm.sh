#!/bin/bash
# Force the LocalStack CloudWatch alarm to ALARM to exercise SNS/Lambda handling.
aws cloudwatch set-alarm-state \
  --alarm-name cloudsentinel-high-cpu-alarm \
  --state-value ALARM \
  --state-reason "Simulation Trigger" \
  --endpoint-url=http://localhost:4566
