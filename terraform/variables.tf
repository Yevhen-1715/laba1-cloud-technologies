variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "eu-central-1"
}

variable "project_name" {
  description = "Prefix for resource names"
  type        = string
  default     = "knowledge-notes"
}

variable "github_org" {
  description = "GitHub organization or username that owns the repository"
  type        = string
}

variable "github_repo" {
  description = "GitHub repository name (without org)"
  type        = string
}

variable "github_org_id" {
  description = "Numeric GitHub owner ID (owner.id from https://api.github.com/repos/OWNER/REPO)"
  type        = string
}

variable "github_repo_id" {
  description = "Numeric GitHub repository ID (id from https://api.github.com/repos/OWNER/REPO)"
  type        = string
}

variable "db_username" {
  description = "RDS master username"
  type        = string
  default     = "notesadmin"
}

variable "db_name" {
  description = "PostgreSQL database name"
  type        = string
  default     = "notes"
}

variable "jwt_secret" {
  description = "JWT signing secret for the API (pass via terraform.tfvars, never commit)"
  type        = string
  sensitive   = true
}

variable "container_image" {
  description = "Full ECR image URI with tag. Leave empty on first apply; push image then force ECS deployment."
  type        = string
  default     = ""
}

variable "desired_count" {
  description = "Number of ECS tasks (set 0 until the first image is in ECR if needed)"
  type        = number
  default     = 1
}

variable "alert_email" {
  description = "Email for CloudWatch alarm notifications"
  type        = string
}

variable "create_github_oidc_provider" {
  description = "Set false if the account already has token.actions.githubusercontent.com OIDC provider"
  type        = bool
  default     = true
}

# --- Лабораторна робота 2 ---

variable "min_capacity" {
  description = "Minimum number of ECS tasks"
  type        = number
  default     = 1
}

variable "max_capacity" {
  description = "Maximum number of ECS tasks"
  type        = number
  default     = 4

  validation {
    condition     = var.max_capacity <= 4
    error_message = "За умовою лабораторної - не більше 4 екземплярів."
  }
}

variable "cpu_target" {
  description = "Target average CPU utilization for autoscaling, %"
  type        = number
  default     = 60
}

variable "cpu_alarm_threshold" {
  description = "CPU threshold for the email alarm, %"
  type        = number
  default     = 70
}

variable "cache_enabled" {
  description = "Create Redis and enable caching of GET /notes"
  type        = bool
  default     = false
}

variable "cache_ttl_seconds" {
  description = "Cache entry lifetime, seconds"
  type        = number
  default     = 30
}
