resource "aws_cloudwatch_event_rule" "start_rule" {
  name                = "${var.project_name}-${var.environment}-start-ec2"
  schedule_expression = var.start_cron_utc

  tags = {
    Name = "${var.project_name}-${var.environment}-start-ec2"
  }
}

resource "aws_cloudwatch_event_rule" "stop_rule" {
  name                = "${var.project_name}-${var.environment}-stop-ec2"
  schedule_expression = var.stop_cron_utc

  tags = {
    Name = "${var.project_name}-${var.environment}-stop-ec2"
  }
}

resource "aws_cloudwatch_event_target" "start_target" {
  rule      = aws_cloudwatch_event_rule.start_rule.name
  target_id = "StartEC2Instances"
  arn       = "arn:aws:ssm:${var.aws_region}:${data.aws_caller_identity.current.account_id}:automation-definition/AWS-StartEC2Instance:$DEFAULT"
  role_arn  = aws_iam_role.events_invoke_ssm_role.arn

  input = jsonencode({
    InstanceId           = [aws_instance.lab.id]
    AutomationAssumeRole = [aws_iam_role.ec2_automation.arn]
  })

  depends_on = [aws_iam_role_policy.events_invoke_ssm_policy, aws_iam_role_policy.ec2_automation]
}

resource "aws_cloudwatch_event_target" "stop_target" {
  rule      = aws_cloudwatch_event_rule.stop_rule.name
  target_id = "StopEC2Instances"
  arn       = "arn:aws:ssm:${var.aws_region}:${data.aws_caller_identity.current.account_id}:automation-definition/AWS-StopEC2Instance:$DEFAULT"
  role_arn  = aws_iam_role.events_invoke_ssm_role.arn

  input = jsonencode({
    InstanceId           = [aws_instance.lab.id]
    AutomationAssumeRole = [aws_iam_role.ec2_automation.arn]
  })

  depends_on = [aws_iam_role_policy.events_invoke_ssm_policy, aws_iam_role_policy.ec2_automation]
}
