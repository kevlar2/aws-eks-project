variable "alert_email" {
  type        = string
  description = "Email address subscribed to the events topic. Leave empty to skip the email subscription. Supplied from the ALERT_EMAIL GitHub secret in CI, never committed."
  default     = ""

  validation {
    condition     = var.alert_email == "" || can(regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", var.alert_email))
    error_message = "alert_email must be empty or a valid email address."
  }
}

variable "node_group_asg_name" {
  type        = string
  description = "Name of the Auto Scaling group behind the EKS node group (dimension for the CPU alarm)"
}

variable "cpu_threshold_percent" {
  type        = number
  description = "Average node CPU percentage that triggers the alarm"
  default     = 80

  validation {
    condition     = var.cpu_threshold_percent > 0 && var.cpu_threshold_percent <= 100
    error_message = "cpu_threshold_percent must be between 1 and 100."
  }
}

variable "monthly_budget_usd" {
  type        = number
  description = "Monthly cost budget in USD. Alerts at 80% and 100% of actual spend and 100% of forecast."
  default     = 10

  validation {
    condition     = var.monthly_budget_usd > 0
    error_message = "monthly_budget_usd must be greater than 0."
  }
}

variable "budget_cost_tag_value" {
  type        = string
  description = "Optional value of the Project cost allocation tag to scope the budget to. Null budgets the whole account. The Project tag must be activated as a cost allocation tag in Billing first."
  default     = null
}

variable "log_retention_days" {
  type        = number
  description = "Retention for the notifier Lambda log group. A year is negligible at this volume and keeps a deploy and alert trail."
  default     = 365
}

variable "project_name" {
  type        = string
  description = "Name of the project"
}

variable "environment" {
  type        = string
  description = "Deployment environment name"
  default     = "Dev"

  validation {
    condition     = contains(["Dev", "Stage", "Prod"], var.environment)
    error_message = "environment must be one of: Dev, Stage, Prod"
  }
}

variable "managed_by" {
  type        = string
  description = "Who manages the resource"
  default     = "Terraform"
}

variable "component" {
  type        = string
  description = "Component name for cost attribution"
}

variable "cost_center" {
  type        = string
  description = "Cost center for billing"
}

variable "application_name" {
  type        = string
  description = "Name of the application"
}

variable "service_name" {
  type        = string
  description = "Name of the service"
  default     = "notifications"
}
