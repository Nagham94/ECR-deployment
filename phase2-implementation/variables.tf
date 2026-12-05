variable "region" {
  type    = string
  default = "eu-central-1"
}

variable "github_org" {
  type        = string
  description = "GitHub organization that owns the image publishing repositories."
}

variable "github_org_id" {
  type        = string
  description = "Immutable GitHub organization ID used in OIDC subjects."
}

variable "github_repositories" {
  type        = list(string)
  description = "GitHub repositories allowed to assume the ECR publishing role."
}

variable "github_repository_ids" {
  type        = map(string)
  description = "Immutable GitHub repository IDs, keyed by repository name."
}

variable "create_github_oidc_provider" {
  type        = bool
  default     = true
  description = "Set false if the account already has the GitHub Actions OIDC provider."
}

variable "alert_emails" { type = list(string) }
variable "ecr_monthly_cost_usd" { type = string }
variable "ecr_transfer_limit_gb" { type = string }
variable "ecr_storage_limit_gb" { type = string }
variable "ecr_public_transfer_limit_gb" {
  type        = string
  description = "Monthly ECR Public Internet-ECRPublic-Out-Bytes usage budget in GB."
}
