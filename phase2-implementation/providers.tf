terraform {
  required_version = ">= 1.6"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.60"
    }
  }

  # No backend is configured: Terraform uses local state in this directory.
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project = "controlpoint-ecr-migration"
      Phase   = "2"
      Owner   = "devops"
    }
  }
}

# Amazon ECR Public control-plane resources are managed in us-east-1.
provider "aws" {
  alias  = "ecr_public"
  region = "us-east-1"

  default_tags {
    tags = {
      Project = "controlpoint-ecr-migration"
      Phase   = "2"
      Owner   = "devops"
    }
  }
}

data "aws_caller_identity" "current" {}

locals {
  account_id          = data.aws_caller_identity.current.account_id
  ci_role_name        = "controlpoint-ci-lab-image-push"
  ci_role_arn         = "arn:aws:iam::${local.account_id}:role/${local.ci_role_name}"
  portal_ci_role_name = "controlpoint-ci-local-portal-push"
  portal_ci_role_arn  = "arn:aws:iam::${local.account_id}:role/${local.portal_ci_role_name}"
  portal_repo_name    = "sentry360-lab-portal"
  components          = ["plc", "hmi", "ids", "suricata", "collector", "pentest", "router"]
  repo_prefix         = "controlpoint/sentry360-lab-"

  # Scope Phase 2 access to these repositories only.
  lab_repo_arn_pattern = "arn:aws:ecr:${var.region}:${local.account_id}:repository/${local.repo_prefix}*"
}
