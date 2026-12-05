variable "region" {
  description = "AWS region used for ECR repository ARNs and provider operations."
  type        = string
}

variable "sso_region" {
  type        = string
  description = "Region where IAM Identity Center is enabled."
}

variable "session_duration" {
  description = "Maximum IAM Identity Center session duration."
  type        = string
  default     = "PT1H"
}

variable "requester_user_name" {
  description = "Identity Center UserName to assign the permission set to."
  type        = string
}

variable "labs_runtime_sso_user_name" {
  description = "IAM Identity Center UserName for the person receiving labs runtime Session Manager access."
  type        = string
}

variable "permission_set_name" {
  description = "Name of the IAM Identity Center permission set to create."
  type        = string
  default     = "ECR-Controlpoint-Test"
}

variable "budget_alert_email" {
  description = "Email address that receives the Phase 1 budget alert."
  type        = string
  validation {
    condition     = can(regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", var.budget_alert_email))
    error_message = "budget_alert_email must be a valid email address."
  }
}
