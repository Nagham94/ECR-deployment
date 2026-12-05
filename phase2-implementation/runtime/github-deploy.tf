data "aws_iam_openid_connect_provider" "github" {
  url = "https://token.actions.githubusercontent.com"
}

data "aws_iam_policy_document" "github_deploy_trust" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [data.aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values = [
        "repo:${var.github_org}@${var.github_org_id}/sentry360-lab-cloud-api@${var.github_cloud_repository_ids["sentry360-lab-cloud-api"]}:ref:refs/heads/main"
      ]
    }
  }
}

resource "aws_iam_role" "github_deploy" {
  count = local.github_api_repo_id_ok ? 1 : 0

  name                 = "controlpoint-ci-lab-cloud-deploy"
  assume_role_policy   = data.aws_iam_policy_document.github_deploy_trust.json
  max_session_duration = 3600
}

data "aws_iam_policy_document" "github_deploy" {
  statement {
    sid       = "ECRAuthentication"
    effect    = "Allow"
    actions   = ["ecr:GetAuthorizationToken"]
    resources = ["*"]
  }

  statement {
    sid    = "PublishCloudApiImage"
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
    resources = [local.sentrytwin_repository_arns["cloud-api"]]
  }

  statement {
    sid     = "InspectCloudWebAndKeycloakImages"
    effect  = "Allow"
    actions = ["ecr:DescribeImages"]
    resources = [
      local.sentrytwin_repository_arns["cloud-web"],
      local.sentrytwin_repository_arns["cloud-keycloak"],
    ]
  }

  statement {
    sid       = "ReadDeploymentLogs"
    effect    = "Allow"
    actions   = ["logs:FilterLogEvents"]
    resources = ["${local.deploy_log_group_arn}:*"]
  }

  statement {
    sid     = "SendShellCommandsToRuntimeInstance"
    effect  = "Allow"
    actions = ["ssm:SendCommand"]
    resources = [
      "arn:aws:ec2:${var.region}:${data.aws_caller_identity.current.account_id}:instance/${aws_instance.runtime.id}",
      "arn:aws:ssm:${var.region}::document/AWS-RunShellScript",
    ]
  }

  # GetCommandInvocation does not support resource-level permissions.
  statement {
    sid       = "ReadRunCommandResult"
    effect    = "Allow"
    actions   = ["ssm:GetCommandInvocation"]
    resources = ["*"]
  }
}

resource "aws_iam_role_policy" "github_deploy" {
  count = local.github_api_repo_id_ok ? 1 : 0

  name   = "deploy-labs-cloud-to-runtime-instance"
  role   = aws_iam_role.github_deploy[0].id
  policy = data.aws_iam_policy_document.github_deploy.json
}

data "aws_iam_policy_document" "github_cloud_web_trust" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [data.aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values = [
        "repo:${var.github_org}@${var.github_org_id}/sentry360-lab-cloud-web@${var.github_cloud_repository_ids["sentry360-lab-cloud-web"]}:ref:refs/heads/main"
      ]
    }
  }
}

resource "aws_iam_role" "github_cloud_web_push" {
  count = local.github_web_repo_id_ok ? 1 : 0

  name                 = "controlpoint-ci-lab-cloud-web-push"
  assume_role_policy   = data.aws_iam_policy_document.github_cloud_web_trust.json
  max_session_duration = 3600
}

data "aws_iam_policy_document" "github_cloud_web_push" {
  statement {
    sid       = "ECRAuthentication"
    effect    = "Allow"
    actions   = ["ecr:GetAuthorizationToken"]
    resources = ["*"]
  }

  statement {
    sid    = "PublishCloudWebAndKeycloakImages"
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
    resources = [
      local.sentrytwin_repository_arns["cloud-web"],
      local.sentrytwin_repository_arns["cloud-keycloak"],
    ]
  }
}

resource "aws_iam_role_policy" "github_cloud_web_push" {
  count = local.github_web_repo_id_ok ? 1 : 0

  name   = "push-cloud-web-and-keycloak-images"
  role   = aws_iam_role.github_cloud_web_push[0].id
  policy = data.aws_iam_policy_document.github_cloud_web_push.json
}
