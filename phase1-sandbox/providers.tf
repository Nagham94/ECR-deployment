terraform {
  required_version = ">= 1.6"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.60"
    }
  }
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project   = "controlpoint-ecr-feasibility"
      Phase     = "1"
      Temporary = "true"
      Owner     = "devops"
    }
  }
}

provider "aws" {
  alias  = "sso"
  region = var.sso_region
}

data "aws_caller_identity" "current" {}
