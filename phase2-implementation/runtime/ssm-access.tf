data "aws_iam_user" "essam" {
  user_name = "Essam"
}

data "aws_iam_policy_document" "essam_runtime_ssm" {
  statement {
    sid     = "StartShellOnLabsRuntimeInstance"
    effect  = "Allow"
    actions = ["ssm:StartSession"]
    resources = [
      "arn:aws:ec2:${var.region}:${data.aws_caller_identity.current.account_id}:instance/${aws_instance.runtime.id}",
      "arn:aws:ssm:${var.region}:${data.aws_caller_identity.current.account_id}:document/SSM-SessionManagerRunShell",
    ]
  }

  statement {
    sid    = "ManageEssamsOwnRuntimeSessions"
    effect = "Allow"
    actions = [
      "ssm:TerminateSession",
      "ssm:ResumeSession",
      "ssmmessages:OpenDataChannel",
    ]
    resources = ["arn:aws:ssm:${var.region}:${data.aws_caller_identity.current.account_id}:session/Essam-*"]
  }

  statement {
    sid       = "ReadDefaultSessionDocument"
    effect    = "Allow"
    actions   = ["ssm:GetDocument"]
    resources = ["arn:aws:ssm:${var.region}:${data.aws_caller_identity.current.account_id}:document/SSM-SessionManagerRunShell"]
  }

  statement {
    sid    = "ViewRuntimeAndSessionStatus"
    effect = "Allow"
    actions = [
      "ssm:DescribeSessions",
      "ssm:GetConnectionStatus",
      "ssm:DescribeInstanceInformation",
      "ssm:DescribeInstanceProperties",
      "ec2:DescribeInstances",
    ]
    resources = ["*"]
  }
}

resource "aws_iam_user_policy" "essam_runtime_ssm" {
  name   = "controlpoint-labs-runtime-ssm-session"
  user   = data.aws_iam_user.essam.user_name
  policy = data.aws_iam_policy_document.essam_runtime_ssm.json
}

resource "aws_iam_user" "abdelrahman" {
  name = "abdelrahman"
  path = "/developers/"

  tags = {
    Project = "controlpoint-labs-platform"
    Purpose = "labs-runtime-ssm-access"
  }
}

data "aws_iam_policy_document" "abdelrahman_runtime_ssm" {
  statement {
    sid     = "StartShellOnLabsRuntimeInstance"
    effect  = "Allow"
    actions = ["ssm:StartSession"]
    resources = [
      "arn:aws:ec2:${var.region}:${data.aws_caller_identity.current.account_id}:instance/${aws_instance.runtime.id}",
      "arn:aws:ssm:${var.region}:${data.aws_caller_identity.current.account_id}:document/SSM-SessionManagerRunShell",
    ]
  }

  statement {
    sid     = "ForwardToKeycloakOnLabsRuntimeInstance"
    effect  = "Allow"
    actions = ["ssm:StartSession"]
    resources = [
      "arn:aws:ec2:${var.region}:${data.aws_caller_identity.current.account_id}:instance/${aws_instance.runtime.id}",
      "arn:aws:ssm:${var.region}:${data.aws_caller_identity.current.account_id}:document/AWS-StartPortForwardingSession",
    ]
  }

  statement {
    sid    = "ManageAbdelrahmansOwnRuntimeSessions"
    effect = "Allow"
    actions = [
      "ssm:TerminateSession",
      "ssm:ResumeSession",
      "ssmmessages:OpenDataChannel",
    ]
    resources = ["arn:aws:ssm:${var.region}:${data.aws_caller_identity.current.account_id}:session/abdelrahman-*"]
  }

  statement {
    sid     = "ReadAllowedSessionDocuments"
    effect  = "Allow"
    actions = ["ssm:GetDocument"]
    resources = [
      "arn:aws:ssm:${var.region}:${data.aws_caller_identity.current.account_id}:document/SSM-SessionManagerRunShell",
      "arn:aws:ssm:${var.region}:${data.aws_caller_identity.current.account_id}:document/AWS-StartPortForwardingSession",
    ]
  }

  statement {
    sid    = "ViewRuntimeAndSessionStatus"
    effect = "Allow"
    actions = [
      "ssm:DescribeSessions",
      "ssm:GetConnectionStatus",
      "ssm:DescribeInstanceInformation",
      "ssm:DescribeInstanceProperties",
      "ec2:DescribeInstances",
    ]
    resources = ["*"]
  }
}

resource "aws_iam_user_policy" "abdelrahman_runtime_ssm" {
  name   = "controlpoint-labs-runtime-ssm-session-port-forwarding"
  user   = aws_iam_user.abdelrahman.name
  policy = data.aws_iam_policy_document.abdelrahman_runtime_ssm.json
}
