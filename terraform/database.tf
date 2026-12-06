resource "aws_dynamodb_table" "incidents" {
  name         = "cloudsentinel-incidents"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "incident_id"

  attribute {
    name = "incident_id"
    type = "S"
  }

  # DynamoDB only requires schema declarations for key attributes. `status`
  # is stored as a regular item attribute and does not need an attribute block.
}
