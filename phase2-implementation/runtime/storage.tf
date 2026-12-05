data "aws_caller_identity" "current" {}

locals {
  account_id          = data.aws_caller_identity.current.account_id
  backup_bucket_name  = "controlpoint-labs-backups-${local.account_id}-eu-central-1"
  lab_repository_arns = "arn:aws:ecr:${var.region}:${local.account_id}:repository/controlpoint/sentry360-lab-*"
  sentrytwin_repository_arns = {
    for name in ["cloud-api", "cloud-web", "cloud-keycloak"] : name => "arn:aws:ecr:${var.region}:${local.account_id}:repository/controlpoint/${name}"
  }
  deploy_log_group_arn  = "arn:aws:logs:${var.region}:${local.account_id}:log-group:/controlpoint/cloud-test/deployments"
  deploy_log_stream_arn = "${local.deploy_log_group_arn}:log-stream:*"
  github_api_repo_id_ok = can(regex("^[0-9]+$", lookup(var.github_cloud_repository_ids, "sentry360-lab-cloud-api", "")))
  github_web_repo_id_ok = can(regex("^[0-9]+$", lookup(var.github_cloud_repository_ids, "sentry360-lab-cloud-web", "")))
}

resource "aws_s3_bucket" "backups" {
  bucket        = local.backup_bucket_name
  force_destroy = false

  lifecycle {
    prevent_destroy = true
  }

  tags = {
    Name = "controlpoint-labs-backups"
  }
}

resource "aws_s3_bucket_public_access_block" "backups" {
  bucket                  = aws_s3_bucket.backups.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_ownership_controls" "backups" {
  bucket = aws_s3_bucket.backups.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "backups" {
  bucket = aws_s3_bucket.backups.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "backups" {
  bucket = aws_s3_bucket.backups.id

  rule {
    id     = "expire-backups-after-14-days"
    status = "Enabled"

    filter {
      prefix = ""
    }

    expiration {
      days = 14
    }
  }
}

resource "aws_cloudwatch_log_group" "deployments" {
  name              = "/controlpoint/cloud-test/deployments"
  retention_in_days = 30
}

resource "aws_s3_bucket_policy" "backups_tls_only" {
  bucket = aws_s3_bucket.backups.id
  policy = data.aws_iam_policy_document.backups_tls_only.json
}

data "aws_iam_policy_document" "backups_tls_only" {
  statement {
    sid       = "DenyInsecureTransport"
    effect    = "Deny"
    actions   = ["s3:*"]
    resources = [aws_s3_bucket.backups.arn, "${aws_s3_bucket.backups.arn}/*"]

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }
}
