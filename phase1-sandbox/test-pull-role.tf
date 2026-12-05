data "aws_iam_policy_document" "pull_trust" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${local.account_id}:root"]
    }

    condition {
      test     = "ArnLike"
      variable = "aws:PrincipalArn"
      values = [
        "arn:aws:iam::${local.account_id}:role/aws-reserved/sso.amazonaws.com/*AWSReservedSSO_ControlPointEcrTest_*"
      ]
    }
  }
}

data "aws_iam_policy_document" "pull_only" {
  statement {
    effect = "Allow"
    actions = [
      "ecr:GetDownloadUrlForLayer",
      "ecr:BatchGetImage",
      "ecr:BatchCheckLayerAvailability",
    ]
    resources = [local.test_repo_arn]
  }
}

resource "aws_iam_role" "test_pull" {
  name                 = local.pull_role_name
  assume_role_policy   = data.aws_iam_policy_document.pull_trust.json
  max_session_duration = 43200 # 12h, lets us test URL validity vs. session length
}

resource "aws_iam_role_policy" "test_pull" {
  name   = "ecr-read-controlpoint-test"
  role   = aws_iam_role.test_pull.id
  policy = data.aws_iam_policy_document.pull_only.json
}
