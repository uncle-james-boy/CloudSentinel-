data "aws_iam_policy_document" "lambda_remediation" {
  statement {
    sid    = "IncidentTableAccess"
    effect = "Allow"
    actions = [
      "dynamodb:PutItem",
      "dynamodb:UpdateItem",
    ]
    resources = [aws_dynamodb_table.incidents.arn]
  }

  statement {
    sid    = "InstanceQuarantine"
    effect = "Allow"
    actions = [
      "ec2:DescribeInstances",
      "ec2:ModifyInstanceAttribute",
    ]
    # DescribeInstances does not support resource-level permissions.
    resources = ["*"]
  }
}

resource "aws_iam_policy" "lambda_remediation" {
  name        = "cloudsentinel-lambda-remediation-policy"
  description = "Allows CloudSentinel to record incidents and quarantine EC2 instances."
  policy      = data.aws_iam_policy_document.lambda_remediation.json
}

resource "aws_iam_role_policy_attachment" "lambda_remediation" {
  role       = aws_iam_role.lambda.name
  policy_arn = aws_iam_policy.lambda_remediation.arn
}

# Package the lambda/ directory. Run `npm install --prefix ../lambda` before
# applying so node_modules (including the AWS SDK v3 dependencies) is included.
data "archive_file" "lambda_zip" {
  type        = "zip"
  source_dir  = "${path.module}/../lambda"
  output_path = "${path.module}/cloudsentinel-remediation.zip"
}

resource "aws_lambda_function" "remediation" {
  function_name    = "cloudsentinel-remediation-handler"
  role             = aws_iam_role.lambda.arn
  runtime          = "nodejs18.x"
  handler          = "index.handler"
  filename         = data.archive_file.lambda_zip.output_path
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256

  environment {
    variables = {
      INCIDENTS_TABLE    = aws_dynamodb_table.incidents.name
      NORMAL_SG_ID       = aws_security_group.normal.id
      QUARANTINE_SG_ID   = aws_security_group.quarantine.id
      TARGET_INSTANCE_ID = aws_instance.target.id
    }
  }

  depends_on = [aws_iam_role_policy_attachment.lambda_remediation]
}

resource "aws_lambda_permission" "allow_sns" {
  statement_id  = "AllowExecutionFromSNS"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.remediation.function_name
  principal     = "sns.amazonaws.com"
  source_arn    = aws_sns_topic.alerts.arn
}

resource "aws_sns_topic_subscription" "lambda" {
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "lambda"
  endpoint  = aws_lambda_function.remediation.arn

  depends_on = [aws_lambda_permission.allow_sns]
}
