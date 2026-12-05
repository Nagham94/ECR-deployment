data "aws_ssoadmin_instances" "this" {
  provider = aws.sso
}

data "aws_kms_alias" "image_signing" {
  name = "alias/controlpoint-lab-image-signing"
}

data "aws_kms_alias" "licence_signing" {
  name = "alias/controlpoint-lab-licence-signing"
}

locals {
  sso_instance_arn  = tolist(data.aws_ssoadmin_instances.this.arns)[0]
  identity_store_id = tolist(data.aws_ssoadmin_instances.this.identity_store_ids)[0]
  account_id        = data.aws_caller_identity.current.account_id
  test_repo_arn     = "arn:aws:ecr:${var.region}:${local.account_id}:repository/controlpoint-test/*"
  pull_role_name    = "controlpoint-test-ecr-pull"
}

resource "aws_ssoadmin_permission_set" "ecr_test" {
  provider         = aws.sso
  name             = "ControlPointEcrTest"
  description      = "Phase 1 ECR feasibility test - sandbox only"
  instance_arn     = local.sso_instance_arn
  session_duration = var.session_duration
}

data "aws_iam_policy_document" "ecr_test" {
  statement {
    sid    = "RepoLifecycleAndImages"
    effect = "Allow"
    actions = [
      "ecr:CreateRepository", "ecr:DeleteRepository", "ecr:DescribeRepositories",
      "ecr:TagResource", "ecr:ListImages", "ecr:DescribeImages", "ecr:BatchDeleteImage",
      "ecr:InitiateLayerUpload", "ecr:UploadLayerPart", "ecr:CompleteLayerUpload",
      "ecr:PutImage", "ecr:BatchCheckLayerAvailability", "ecr:BatchGetImage",
      "ecr:GetDownloadUrlForLayer",
    ]
    resources = [local.test_repo_arn]
  }

  statement {
    sid    = "ReadSentry360LabRepositories"
    effect = "Allow"
    actions = [
      "ecr:BatchGetImage",
      "ecr:GetDownloadUrlForLayer",
      "ecr:BatchCheckLayerAvailability",
      "ecr:DescribeImages",
      "ecr:DescribeRepositories",
      "ecr:GetLifecyclePolicy",
    ]
    resources = ["arn:aws:ecr:${var.region}:${local.account_id}:repository/controlpoint/sentry360-lab-*"]
  }

  statement {
    sid    = "ReadPublicPortalRepositoryMetadata"
    effect = "Allow"
    actions = [
      "ecr-public:DescribeRepositories",
      "ecr-public:DescribeImages",
      "ecr-public:DescribeImageTags",
    ]
    resources = ["arn:aws:ecr-public::${local.account_id}:repository/sentry360-lab-portal"]
  }

  statement {
    sid       = "VerifyLabImageSignatures"
    effect    = "Allow"
    actions   = ["kms:GetPublicKey", "kms:DescribeKey"]
    resources = [data.aws_kms_alias.image_signing.target_key_arn]
  }

  statement {
    sid       = "ReadLabLicenceSigningKey"
    effect    = "Allow"
    actions   = ["kms:GetPublicKey", "kms:DescribeKey"]
    resources = [data.aws_kms_alias.licence_signing.target_key_arn]
  }

  # Temporary permission for the clean-pull licence qualification test.
  # Remove this statement when the requester confirms the test is complete.
  statement {
    sid       = "TemporaryLabLicenceQualificationSigning"
    effect    = "Allow"
    actions   = ["kms:Sign"]
    resources = [data.aws_kms_alias.licence_signing.target_key_arn]

    condition {
      test     = "StringEquals"
      variable = "kms:SigningAlgorithm"
      values   = ["ED25519_SHA_512"]
    }
    condition {
      test     = "StringEquals"
      variable = "kms:MessageType"
      values   = ["RAW"]
    }
  }

  statement {
    sid       = "EcrAuthToken"
    effect    = "Allow"
    actions   = ["ecr:GetAuthorizationToken"]
    resources = ["*"]
  }

  statement {
    sid       = "AssumeTestPullRole"
    effect    = "Allow"
    actions   = ["sts:AssumeRole"]
    resources = ["arn:aws:iam::${local.account_id}:role/${local.pull_role_name}"]
  }

  statement {
    sid    = "DenyAccountLevelChanges"
    effect = "Deny"
    actions = [
      "organizations:*", "sso:*", "sso-directory:*", "identitystore:*", "iam:*",
      "guardduty:*", "cloudtrail:*", "inspector2:*", "ecr:PutRegistryScanningConfiguration",
      "ecr:PutRegistryPolicy", "ecr:PutReplicationConfiguration", "ecr:CreatePullThroughCacheRule",
      "ecr:PutAccountSetting",
    ]
    resources = ["*"]
  }
}

resource "aws_ssoadmin_permission_set_inline_policy" "ecr_test" {
  provider           = aws.sso
  instance_arn       = local.sso_instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.ecr_test.arn
  inline_policy      = data.aws_iam_policy_document.ecr_test.json
}

data "aws_identitystore_user" "requester" {
  provider          = aws.sso
  identity_store_id = local.identity_store_id
  alternate_identifier {
    unique_attribute {
      attribute_path  = "UserName"
      attribute_value = var.requester_user_name
    }
  }
}

resource "aws_ssoadmin_account_assignment" "requester" {
  provider           = aws.sso
  instance_arn       = local.sso_instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.ecr_test.arn
  principal_id       = data.aws_identitystore_user.requester.user_id
  principal_type     = "USER"
  target_id          = local.account_id
  target_type        = "AWS_ACCOUNT"
}

# Separate least-privilege access for Keycloak administration via Session
# Manager. Keep this separate from the broader ECR tester permission set.
resource "aws_ssoadmin_permission_set" "labs_runtime_session" {
  provider         = aws.sso
  name             = "ControlPointLabsRuntimeSession"
  description      = "Session Manager access to the ControlPoint labs runtime instance"
  instance_arn     = local.sso_instance_arn
  session_duration = var.session_duration
}

data "aws_iam_policy_document" "labs_runtime_session" {
  statement {
    sid     = "StartShellAndKeycloakPortForwardOnRuntimeInstance"
    effect  = "Allow"
    actions = ["ssm:StartSession"]
    resources = [
      "arn:aws:ec2:${var.region}:${local.account_id}:instance/i-01670b940de33cdef",
      "arn:aws:ssm:${var.region}::document/SSM-SessionManagerRunShell",
      "arn:aws:ssm:${var.region}::document/AWS-StartPortForwardingSession",
    ]
  }

  statement {
    sid    = "ManageOnlySessionsStartedByThisIdentity"
    effect = "Allow"
    actions = [
      "ssm:TerminateSession",
      "ssm:ResumeSession",
      "ssmmessages:OpenDataChannel",
    ]
    resources = ["arn:aws:ssm:${var.region}:${local.account_id}:session/*"]

    condition {
      test     = "StringEquals"
      variable = "ssm:resourceTag/aws:ssmmessages:session-id"
      values   = ["$${aws:userid}"]
    }
  }

  statement {
    sid    = "ReadSessionDocumentsAndStatus"
    effect = "Allow"
    actions = [
      "ssm:GetDocument",
      "ssm:DescribeSessions",
      "ssm:GetConnectionStatus",
      "ssm:DescribeInstanceInformation",
      "ssm:DescribeInstanceProperties",
      "ec2:DescribeInstances",
    ]
    resources = ["*"]
  }
}

resource "aws_ssoadmin_permission_set_inline_policy" "labs_runtime_session" {
  provider           = aws.sso
  instance_arn       = local.sso_instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.labs_runtime_session.arn
  inline_policy      = data.aws_iam_policy_document.labs_runtime_session.json
}

data "aws_identitystore_user" "labs_runtime_user" {
  provider          = aws.sso
  identity_store_id = local.identity_store_id

  alternate_identifier {
    unique_attribute {
      attribute_path  = "UserName"
      attribute_value = var.labs_runtime_sso_user_name
    }
  }
}

resource "aws_ssoadmin_account_assignment" "labs_runtime_user" {
  provider           = aws.sso
  instance_arn       = local.sso_instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.labs_runtime_session.arn
  principal_id       = data.aws_identitystore_user.labs_runtime_user.user_id
  principal_type     = "USER"
  target_id          = local.account_id
  target_type        = "AWS_ACCOUNT"
}
