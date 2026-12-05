# The account principal enables IAM policies in this account to delegate
# permissions on each key. The role and tester grants remain scoped in IAM.
data "aws_iam_policy_document" "kms_account_access" {
  statement {
    sid    = "EnableAccountIAMPolicies"
    effect = "Allow"

    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${local.account_id}:root"]
    }

    actions   = ["kms:*"]
    resources = ["*"]
  }
}

data "aws_iam_policy_document" "licence_key_policy" {
  source_policy_documents = [data.aws_iam_policy_document.kms_account_access.json]

  statement {
    sid    = "DenyCIImageRoleUse"
    effect = "Deny"

    principals {
      type        = "AWS"
      identifiers = [local.ci_role_arn]
    }

    actions   = ["kms:*"]
    resources = ["*"]
  }
}

resource "aws_kms_key" "image_signing" {
  description              = "Cosign signing key for ControlPoint lab images"
  customer_master_key_spec = "ECC_NIST_P256"
  key_usage                = "SIGN_VERIFY"
  deletion_window_in_days  = 30
  policy                   = data.aws_iam_policy_document.kms_account_access.json

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_kms_alias" "image_signing" {
  name          = "alias/controlpoint-lab-image-signing"
  target_key_id = aws_kms_key.image_signing.key_id
}

resource "aws_kms_key" "licence_signing" {
  description              = "Ed25519 signing key for ControlPoint lab licences"
  customer_master_key_spec = "ECC_NIST_EDWARDS25519"
  key_usage                = "SIGN_VERIFY"
  deletion_window_in_days  = 30
  policy                   = data.aws_iam_policy_document.licence_key_policy.json

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_kms_alias" "licence_signing" {
  name          = "alias/controlpoint-lab-licence-signing"
  target_key_id = aws_kms_key.licence_signing.key_id
}
