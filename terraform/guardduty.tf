resource "aws_guardduty_detector" "this" {
  enable                       = true
  finding_publishing_frequency = "FIFTEEN_MINUTES"

  tags = {
    Name = "${var.project_name}-${var.environment}-guardduty"
  }
}

resource "aws_sns_topic" "security_findings" {
  name              = "${var.project_name}-${var.environment}-security-findings"
  kms_master_key_id = aws_kms_key.security_findings.arn

  tags = {
    Name = "${var.project_name}-${var.environment}-security-findings"
  }
}

resource "aws_cloudwatch_event_rule" "guardduty_findings" {
  name        = "${var.project_name}-${var.environment}-guardduty-findings"
  description = "Forward GuardDuty findings to the lab notification email"

  event_pattern = jsonencode({
    source      = ["aws.guardduty"]
    detail-type = ["GuardDuty Finding"]
  })

  tags = {
    Name = "${var.project_name}-${var.environment}-guardduty-findings"
  }
}

resource "aws_kms_key" "security_findings" {
  description             = "Encrypt lab security notifications"
  deletion_window_in_days = 7
  enable_key_rotation     = true

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "EnableAccountIAMPermissions"
      Effect    = "Allow"
      Principal = { AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root" }
      Action    = "kms:*"
      Resource  = "*"
    }]
  })
}

resource "aws_iam_role" "security_findings" {
  name = "${var.project_name}-${var.environment}-findings-publisher"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "events.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy" "security_findings" {
  name = "${var.project_name}-${var.environment}-findings-publisher"
  role = aws_iam_role.security_findings.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = "sns:Publish"
        Resource = aws_sns_topic.security_findings.arn
      },
      {
        Effect   = "Allow"
        Action   = ["kms:GenerateDataKey", "kms:Decrypt"]
        Resource = aws_kms_key.security_findings.arn
      }
    ]
  })
}

resource "aws_cloudwatch_event_target" "guardduty_findings" {
  rule      = aws_cloudwatch_event_rule.guardduty_findings.name
  target_id = "SecurityFindingsEmail"
  arn       = aws_sns_topic.security_findings.arn
  role_arn  = aws_iam_role.security_findings.arn

  depends_on = [aws_iam_role_policy.security_findings]
}

resource "aws_sns_topic_subscription" "security_findings_email" {
  topic_arn = aws_sns_topic.security_findings.arn
  protocol  = "email"
  endpoint  = var.notification_email
}
