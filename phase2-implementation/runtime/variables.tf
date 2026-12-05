variable "region" {
  type    = string
  default = "eu-central-1"
}

variable "github_org" {
  type    = string
  default = "controlpoint-io"
}

variable "github_org_id" {
  type    = string
  default = "290781711"
}

# Immutable GitHub repository IDs allowed to publish and deploy SentryTwin.
variable "github_cloud_repository_ids" {
  type        = map(string)
  description = "Immutable GitHub repository IDs keyed by repository name."
  default = {
    "sentry360-lab-cloud-api" = "1470723195"
    "sentry360-lab-cloud-web" = "1470723295"
  }

  validation {
    condition = alltrue([
      for repository_id in values(var.github_cloud_repository_ids) :
      can(regex("^[0-9]+$", repository_id))
    ])
    error_message = "GitHub repository IDs must contain decimal digits only."
  }
}

variable "vpc_cidr" {
  type        = string
  default     = "10.80.0.0/16"
  description = "CIDR block for this isolated labs runtime VPC."
}

variable "public_subnet_cidr" {
  type        = string
  default     = "10.80.1.0/24"
  description = "Public subnet CIDR for the single EC2 runtime instance."
}

variable "app_domain" {
  type        = string
  default     = "labs.sentry360.io"
  description = "Public application hostname to configure in the app deployment."
}

variable "keycloak_domain" {
  type        = string
  default     = "auth.labs.sentry360.io"
  description = "Public Keycloak hostname to configure in the app deployment."
}

variable "api_domain" {
  type        = string
  default     = "api.labs.sentry360.io"
  description = "Public API hostname to configure in the app deployment."
}
