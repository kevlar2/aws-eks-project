# ==============================================================================
# GitHub Actions OIDC Provider and CI/CD IAM Role
# ==============================================================================
variable "github_org" {
  description = "GitHub organization or username"
  type        = string
}

variable "github_repo" {
  description = "GitHub repository name (without org prefix)"
  type        = string
}

variable "environment" {
  description = "Deployment environment"
  type        = string
  default     = "Dev"
}

variable "state_bucket" {
  description = "S3 bucket for Terraform state"
  type        = string
}

variable "ecr_repository_arns" {
  description = "List of ECR repository ARN patterns the CI role can push to"
  type        = list(string)
  default     = []
}

variable "enable_infra_permissions" {
  description = "Grant permissions to create/modify/delete infrastructure (VPC, EKS, IAM, EC2, ECR)"
  type        = bool
  default     = false
}

variable "sns_topic_arns" {
  type        = list(string)
  description = "SNS topic ARNs the CI role may publish deploy events to"
  default     = []
}
