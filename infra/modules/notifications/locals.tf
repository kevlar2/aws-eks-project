locals {
  name_prefix = lower("${var.project_name}-${var.environment}")
  topic_name  = "${local.name_prefix}-events"
  lambda_name = "${local.name_prefix}-notifier"

  # Common tags applied to all resources
  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = var.managed_by
    Component   = var.component
    CostCenter  = var.cost_center
    Application = var.application_name
    Service     = var.service_name
  }
}
