resource "aws_cloudwatch_metric_alarm" "high_cpu" {
  alarm_name          = "cloudsentinel-high-cpu-alarm"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = 60
  statistic           = "Average"
  threshold           = 80
  alarm_description   = "Triggers remediation when the target EC2 CPU average exceeds 80 percent."

  dimensions = {
    InstanceId = aws_instance.target.id
  }

  alarm_actions = [aws_sns_topic.alerts.arn]
}
