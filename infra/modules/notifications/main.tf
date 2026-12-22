data "aws_caller_identity" "current" {}

# ==============================================================================
# SNS topic: one hub for deploy events, alarms and budget alerts
# ==============================================================================
resource "aws_sns_topic" "events" {
  name = local.topic_name

  tags = merge(local.common_tags, {
    Name = local.topic_name
  })
}

data "aws_iam_policy_document" "topic" {
  statement {
    sid = "AllowAccountOwner"
    actions = [
      "sns:Publish",
      "sns:Subscribe",
      "sns:GetTopicAttributes",
      "sns:SetTopicAttributes",
      "sns:ListSubscriptionsByTopic",
      "sns:AddPermission",
      "sns:RemovePermission",
      "sns:DeleteTopic",
    ]
    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"]
    }
    resources = [aws_sns_topic.events.arn]
  }

  # CloudWatch alarms and AWS Budgets publish as service principals
  statement {
    sid       = "AllowAlarmsAndBudgets"
    actions   = ["sns:Publish"]
    resources = [aws_sns_topic.events.arn]
    principals {
      type        = "Service"
      identifiers = ["cloudwatch.amazonaws.com", "budgets.amazonaws.com"]
    }
    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [data.aws_caller_identity.current.account_id]
    }
  }
}

resource "aws_sns_topic_policy" "events" {
  arn    = aws_sns_topic.events.arn
  policy = data.aws_iam_policy_document.topic.json
}

resource "aws_sns_topic_subscription" "email" {
  count = var.alert_email == "" ? 0 : 1

  topic_arn = aws_sns_topic.events.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

# ==============================================================================
# Lambda notifier: normalises deploy events, alarms and budgets into one log line
# ==============================================================================
data "archive_file" "notifier" {
  type        = "zip"
  source_file = "${path.module}/lambda/notifier.py"
  output_path = "${path.module}/lambda/notifier.zip"
}

data "aws_iam_policy_document" "lambda_assume" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "notifier" {
  name               = "${local.lambda_name}-role"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume.json

  tags = merge(local.common_tags, {
    Name = "${local.lambda_name}-role"
  })
}

resource "aws_iam_role_policy_attachment" "notifier_logs" {
  role       = aws_iam_role.notifier.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

# Created before the function so Terraform owns it and the retention applies
resource "aws_cloudwatch_log_group" "notifier" {
  name              = "/aws/lambda/${local.lambda_name}"
  retention_in_days = var.log_retention_days

  tags = merge(local.common_tags, {
    Name = "/aws/lambda/${local.lambda_name}"
  })
}

resource "aws_lambda_function" "notifier" {
  function_name    = local.lambda_name
  role             = aws_iam_role.notifier.arn
  runtime          = "python3.12"
  handler          = "notifier.handler"
  filename         = data.archive_file.notifier.output_path
  source_code_hash = data.archive_file.notifier.output_base64sha256
  timeout          = 10
  memory_size      = 128

  tags = merge(local.common_tags, {
    Name = local.lambda_name
  })

  depends_on = [
    aws_cloudwatch_log_group.notifier,
    aws_iam_role_policy_attachment.notifier_logs,
  ]
}

resource "aws_lambda_permission" "sns" {
  statement_id  = "AllowSNSInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.notifier.function_name
  principal     = "sns.amazonaws.com"
  source_arn    = aws_sns_topic.events.arn
}

resource "aws_sns_topic_subscription" "lambda" {
  topic_arn = aws_sns_topic.events.arn
  protocol  = "lambda"
  endpoint  = aws_lambda_function.notifier.arn

  depends_on = [aws_lambda_permission.sns]
}

# ==============================================================================
# Alarm: sustained high CPU on the EKS worker nodes (EC2)
#
# This overlaps with the node CPU alert that Alertmanager will provide. The
# overlap is deliberate: this alarm runs in CloudWatch, outside the cluster, so
# it still fires if Prometheus or Alertmanager are down.
# ==============================================================================
resource "aws_cloudwatch_metric_alarm" "nodes_cpu" {
  alarm_name          = "${local.name_prefix}-nodes-cpu-high"
  alarm_description   = "Average CPU of the EKS worker nodes is above ${var.cpu_threshold_percent}% for 10 minutes"
  namespace           = "AWS/EC2"
  metric_name         = "CPUUtilization"
  statistic           = "Average"
  period              = 300
  evaluation_periods  = 2
  threshold           = var.cpu_threshold_percent
  comparison_operator = "GreaterThanThreshold"
  treat_missing_data  = "notBreaching"

  dimensions = {
    AutoScalingGroupName = var.node_group_asg_name
  }

  alarm_actions = [aws_sns_topic.events.arn]
  ok_actions    = [aws_sns_topic.events.arn]

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-nodes-cpu-high"
  })

  depends_on = [aws_sns_topic_policy.events]
}

# ==============================================================================
# Budget: monthly cost alerts to the same topic
# ==============================================================================
resource "aws_budgets_budget" "monthly" {
  name         = "${local.name_prefix}-monthly-cost"
  budget_type  = "COST"
  limit_amount = tostring(var.monthly_budget_usd)
  limit_unit   = "USD"
  time_unit    = "MONTHLY"

  dynamic "cost_filter" {
    for_each = var.budget_cost_tag_value == null ? [] : [1]
    content {
      name   = "TagKeyValue"
      values = [format("user:Project$%s", var.budget_cost_tag_value)]
    }
  }

  notification {
    comparison_operator       = "GREATER_THAN"
    threshold                 = 80
    threshold_type            = "PERCENTAGE"
    notification_type         = "ACTUAL"
    subscriber_sns_topic_arns = [aws_sns_topic.events.arn]
  }

  notification {
    comparison_operator       = "GREATER_THAN"
    threshold                 = 100
    threshold_type            = "PERCENTAGE"
    notification_type         = "ACTUAL"
    subscriber_sns_topic_arns = [aws_sns_topic.events.arn]
  }

  notification {
    comparison_operator       = "GREATER_THAN"
    threshold                 = 100
    threshold_type            = "PERCENTAGE"
    notification_type         = "FORECASTED"
    subscriber_sns_topic_arns = [aws_sns_topic.events.arn]
  }

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-monthly-cost"
  })

  depends_on = [aws_sns_topic_policy.events]
}
