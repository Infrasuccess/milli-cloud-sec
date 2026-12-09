mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "123456789012"
    }
  }

  mock_data "aws_availability_zones" {
    defaults = {
      names = ["us-east-1a"]
    }
  }
}

run "scheduled_actions_and_notifications" {
  command = apply

  variables {
    notification_email = "lab@example.com"
  }

  assert {
    condition = try(
      jsondecode(aws_cloudwatch_event_target.start_target.input).InstanceId == [aws_instance.lab.id] &&
      jsondecode(aws_cloudwatch_event_target.start_target.input).AutomationAssumeRole == [aws_iam_role.ec2_automation.arn] &&
      jsondecode(aws_cloudwatch_event_target.stop_target.input).InstanceId == [aws_instance.lab.id] &&
      jsondecode(aws_cloudwatch_event_target.stop_target.input).AutomationAssumeRole == [aws_iam_role.ec2_automation.arn],
      false
    )
    error_message = "Scheduled runbooks must receive the instance ID and an Automation role as direct parameters."
  }

  assert {
    condition = try(
      contains(jsondecode(aws_iam_role_policy.ec2_automation.policy).Statement[0].Action, "ec2:StartInstances") &&
      contains(jsondecode(aws_iam_role_policy.ec2_automation.policy).Statement[0].Action, "ec2:StopInstances") &&
      jsondecode(aws_iam_role_policy.ec2_automation.policy).Statement[0].Resource == aws_instance.lab.arn &&
      jsondecode(aws_iam_role_policy.events_invoke_ssm_policy.policy).Statement[1].Resource == aws_iam_role.ec2_automation.arn,
      false
    )
    error_message = "The scheduler must be able to pass a role limited to starting and stopping the lab instance."
  }

  assert {
    condition = try(
      aws_sns_topic.security_findings.kms_master_key_id == aws_kms_key.security_findings.arn &&
      aws_cloudwatch_event_target.guardduty_findings.role_arn == aws_iam_role.security_findings.arn &&
      jsondecode(aws_iam_role_policy.security_findings.policy).Statement[0].Resource == aws_sns_topic.security_findings.arn &&
      jsondecode(aws_iam_role_policy.security_findings.policy).Statement[1].Resource == aws_kms_key.security_findings.arn,
      false
    )
    error_message = "Encrypted GuardDuty notifications must use an authorized EventBridge role and a customer-managed KMS key."
  }
}
