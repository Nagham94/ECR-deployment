resource "aws_ecrpublic_repository" "portal" {
  provider        = aws.ecr_public
  repository_name = local.portal_repo_name

  catalog_data {
    description       = "ControlPoint Local Platform (Portal) container image."
    architectures     = ["ARM 64", "x86-64"]
    operating_systems = ["Linux"]
  }
}

data "aws_iam_policy_document" "portal_ci_trust" {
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
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values   = ["repo:controlpoint-io@290781711/sentry360-lab-local@1470723090:environment:release"]
    }
  }
}

data "aws_iam_policy_document" "portal_ci" {
  statement {
    sid       = "AuthenticateToECRPublic"
    effect    = "Allow"
    actions   = ["ecr-public:GetAuthorizationToken", "sts:GetServiceBearerToken"]
    resources = ["*"]
  }

  statement {
    sid    = "PushPortalImage"
    effect = "Allow"
    actions = [
      "ecr-public:BatchCheckLayerAvailability",
      "ecr-public:InitiateLayerUpload",
      "ecr-public:UploadLayerPart",
      "ecr-public:CompleteLayerUpload",
      "ecr-public:PutImage",
    ]
    resources = [aws_ecrpublic_repository.portal.arn]
  }

  statement {
    sid    = "VerifyPortalPublication"
    effect = "Allow"
    actions = [
      "ecr-public:DescribeImages",
      "ecr-public:DescribeImageTags",
      "ecr-public:DescribeRepositories",
    ]
    resources = [aws_ecrpublic_repository.portal.arn]
  }

  statement {
    sid       = "ReadImageSigningKey"
    effect    = "Allow"
    actions   = ["kms:GetPublicKey", "kms:DescribeKey"]
    resources = [aws_kms_key.image_signing.arn]
  }

  statement {
    sid       = "SignPortalImages"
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

resource "aws_iam_role" "portal_ci" {
  name                 = local.portal_ci_role_name
  assume_role_policy   = data.aws_iam_policy_document.portal_ci_trust.json
  max_session_duration = 3600
}

resource "aws_iam_role_policy" "portal_ci" {
  name   = "publish-local-portal-to-ecr-public"
  role   = aws_iam_role.portal_ci.id
  policy = data.aws_iam_policy_document.portal_ci.json
}
