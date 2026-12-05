variable "region" {
  description = "AWS region used by the LocalStack provider."
  type        = string
  default     = "us-east-1"
}

variable "instance_type" {
  description = "Instance type for the mock EC2 target."
  type        = string
  default     = "t2.micro"
}
