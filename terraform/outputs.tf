output "ec2_instance_id" {
  description = "ID of the CloudSentinel mock EC2 target."
  value       = aws_instance.target.id
}

output "normal_security_group_id" {
  description = "ID of the normal security group."
  value       = aws_security_group.normal.id
}

output "quarantine_security_group_id" {
  description = "ID of the quarantine security group."
  value       = aws_security_group.quarantine.id
}

output "sns_topic_arn" {
  description = "ARN of the CloudSentinel alerts SNS topic."
  value       = aws_sns_topic.alerts.arn
}

output "incidents_table_name" {
  description = "Name of the DynamoDB incidents table."
  value       = aws_dynamodb_table.incidents.name
}
