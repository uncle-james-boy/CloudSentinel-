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
