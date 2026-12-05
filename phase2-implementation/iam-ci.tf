# Create the GitHub Actions OIDC provider, or reuse the account's existing one.
resource "aws_iam_openid_connect_provider" "github" {
  count          = var.create_github_oidc_provider ? 1 : 0
  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]
}

data "aws_iam_openid_connect_provider" "github" {
  count = var.create_github_oidc_provider ? 0 : 1
  url   = "https://token.actions.githubusercontent.com"
}

locals {
  github_oidc_arn = var.create_github_oidc_provider ? aws_iam_openid_connect_provider.github[0].arn : data.aws_iam_openid_connect_provider.github[0].arn
}

data "aws_iam_policy_document" "ci_trust" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [local.github_oidc_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      # GitHub immutable subjects include organization and repository IDs.
      # Restrict assumption to the configured release Environment.
      test     = "StringLike"
      variable = "token.actions.githubusercontent.com:sub"
      values = [
        for repository in var.github_repositories :
        "repo:${var.github_org}@${var.github_org_id}/${repository}@${var.github_repository_ids[repository]}:environment:release"
      ]
    }
  }
}

data "aws_iam_policy_document" "ci_push" {
  statement {
    sid       = "AuthToken"
    effect    = "Allow"
    actions   = ["ecr:GetAuthorizationToken"]
    resources = ["*"]
  }

  statement {
    sid    = "PushLabImages"
    effect = "Allow"
    actions = [
      "ecr:BatchCheckLayerAvailability",
      "ecr:InitiateLayerUpload",
      "ecr:UploadLayerPart",
      "ecr:CompleteLayerUpload",
      "ecr:PutImage",
      "ecr:BatchGetImage",
      "ecr:DescribeImages",
    ]
    resources = [local.lab_repo_arn_pattern]
  }

  statement {
    sid       = "ReadImageSignatureLayers"
    effect    = "Allow"
    actions   = ["ecr:GetDownloadUrlForLayer"]
    resources = [local.lab_repo_arn_pattern]
  }

  statement {
    sid       = "ReadImageSigningKey"
    effect    = "Allow"
    actions   = ["kms:GetPublicKey", "kms:DescribeKey"]
    resources = [aws_kms_key.image_signing.arn]
  }

  statement {
    sid       = "SignLabImages"
    effect    = "Allow"
    actions   = ["kms:Sign"]
    resources = [aws_kms_key.image_signing.arn]

    condition {
      test     = "StringEquals"
      variable = "kms:SigningAlgorithm"
      values   = ["ECDSA_SHA_256"]
    }
  }
}

resource "aws_iam_role" "ci_push" {
  name                 = local.ci_role_name
  assume_role_policy   = data.aws_iam_policy_document.ci_trust.json
  max_session_duration = 3600
}

resource "aws_iam_role_policy" "ci_push" {
  name   = "push-sentry360-lab-images"
  role   = aws_iam_role.ci_push.id
  policy = data.aws_iam_policy_document.ci_push.json
}
