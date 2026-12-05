# Phase 2 extension to the existing Phase 1 test role. This grants read access
# to the Phase 2 repositories while preserving the existing controlpoint-test/* policy.
resource "aws_iam_role_policy" "test_pull_sentry360" {
  name = "ecr-read-sentry360-lab"
  role = aws_iam_role.test_pull.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid    = "ReadSentry360LabImages"
      Effect = "Allow"
      Action = [
        "ecr:BatchGetImage",
        "ecr:GetDownloadUrlForLayer",
        "ecr:BatchCheckLayerAvailability",
        "ecr:DescribeImages",
        "ecr:DescribeRepositories",
        "ecr:GetLifecyclePolicy",
      ]
      Resource = "arn:aws:ecr:${var.region}:${local.account_id}:repository/controlpoint/sentry360-lab-*"
    }]
  })
}
