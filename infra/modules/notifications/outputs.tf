output "topic_arn" {
  description = "ARN of the events topic (set as the SNS_TOPIC_ARN GitHub secret)"
  value       = aws_sns_topic.events.arn
}

output "topic_name" {
  description = "Name of the events topic"
  value       = aws_sns_topic.events.name
}

output "lambda_function_name" {
  description = "Name of the notifier Lambda function"
  value       = aws_lambda_function.notifier.function_name
}

output "cpu_alarm_name" {
  description = "Name of the node CPU alarm"
  value       = aws_cloudwatch_metric_alarm.nodes_cpu.alarm_name
}

output "budget_name" {
  description = "Name of the monthly cost budget"
  value       = aws_budgets_budget.monthly.name
}
