data "aws_ssm_parameter" "ubuntu_2404_ami" {
  name = "/aws/service/canonical/ubuntu/server/24.04/stable/current/amd64/hvm/ebs-gp3/ami-id"
}

data "aws_kms_alias" "licence_signing" {
  name = "alias/controlpoint-lab-licence-signing"
}

resource "aws_iam_role" "runtime_instance" {
  name = "controlpoint-labs-runtime-instance"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "runtime_ssm_core" {
  role       = aws_iam_role.runtime_instance.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

data "aws_iam_policy_document" "runtime_instance" {
  statement {
    sid       = "ECRAuthentication"
    effect    = "Allow"
    actions   = ["ecr:GetAuthorizationToken"]
    resources = ["*"]
  }

  statement {
    sid    = "PullPrivateLabImages"
    effect = "Allow"
    actions = [
      "ecr:BatchGetImage",
      "ecr:GetDownloadUrlForLayer",
      "ecr:BatchCheckLayerAvailability",
      "ecr:DescribeImages",
      "ecr:DescribeRepositories",
    ]
    resources = [local.lab_repository_arns]
  }

  statement {
    sid    = "PullSentryTwinImages"
    effect = "Allow"
    actions = [
      "ecr:BatchCheckLayerAvailability",
      "ecr:BatchGetImage",
      "ecr:GetDownloadUrlForLayer",
    ]
    resources = values(local.sentrytwin_repository_arns)
  }

  statement {
    sid       = "SignLearnerLicences"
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
    sid       = "ReadLicenceSigningPublicKey"
    effect    = "Allow"
    actions   = ["kms:GetPublicKey"]
    resources = [data.aws_kms_alias.licence_signing.target_key_arn]
  }

  statement {
    sid       = "ListLicenceBackupBucket"
    effect    = "Allow"
    actions   = ["s3:ListBucket"]
    resources = [aws_s3_bucket.backups.arn]
  }

  statement {
    sid    = "ReadAndWriteLicenceBackups"
    effect = "Allow"
    actions = [
      "s3:PutObject",
      "s3:GetObject",
    ]
    resources = ["${aws_s3_bucket.backups.arn}/*"]
  }

  statement {
    sid    = "WriteDeploymentCommandLogs"
    effect = "Allow"
    actions = [
      "logs:CreateLogStream",
      "logs:PutLogEvents",
    ]
    resources = [local.deploy_log_stream_arn]
  }

  statement {
    sid       = "DescribeDeploymentLogStreams"
    effect    = "Allow"
    actions   = ["logs:DescribeLogStreams"]
    resources = [local.deploy_log_group_arn]
  }

  statement {
    sid       = "DiscoverDeploymentLogGroup"
    effect    = "Allow"
    actions   = ["logs:DescribeLogGroups"]
    resources = ["*"]
  }
}

resource "aws_iam_role_policy" "runtime_instance" {
  name   = "labs-runtime-ecr-kms-s3"
  role   = aws_iam_role.runtime_instance.id
  policy = data.aws_iam_policy_document.runtime_instance.json
}

resource "aws_iam_instance_profile" "runtime" {
  name = "controlpoint-labs-runtime-instance"
  role = aws_iam_role.runtime_instance.name
}

resource "aws_instance" "runtime" {
  ami                         = data.aws_ssm_parameter.ubuntu_2404_ami.value
  instance_type               = "t3.large"
  subnet_id                   = aws_subnet.public.id
  vpc_security_group_ids      = [aws_security_group.runtime.id]
  iam_instance_profile        = aws_iam_instance_profile.runtime.name
  associate_public_ip_address = false
  user_data_replace_on_change = false

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
  }

  root_block_device {
    volume_size           = 50
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  user_data = <<-USERDATA
    #!/bin/bash
    set -euo pipefail
    exec > >(tee -a /var/log/controlpoint-bootstrap.log | logger -t controlpoint-bootstrap -s 2>/dev/console) 2>&1

    apt-get update
    apt-get install -y ca-certificates curl snapd
    install -m 0755 -d /etc/apt/keyrings
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
    chmod a+r /etc/apt/keyrings/docker.asc
    ARCH="$(dpkg --print-architecture)"
    CODENAME="$(. /etc/os-release && echo "$VERSION_CODENAME")"
    echo "deb [arch=$ARCH signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu $CODENAME stable" > /etc/apt/sources.list.d/docker.list
    apt-get update
    apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
    systemctl enable --now docker
    usermod -aG docker ubuntu

    if ! snap list amazon-ssm-agent >/dev/null 2>&1; then
      snap install amazon-ssm-agent --classic
    fi
    snap start --enable amazon-ssm-agent

    install -d -o ubuntu -g ubuntu -m 0750 /opt/controlpoint/labs
    install -d -o ubuntu -g ubuntu -m 0750 /var/backups/controlpoint
  USERDATA

  tags = {
    Name = "controlpoint-labs-runtime"
    Role = "labs-runtime"
  }

  depends_on = [aws_iam_role_policy_attachment.runtime_ssm_core]

  lifecycle {
    # The EIP association makes EC2 report a public address even though the
    # subnet does not auto-assign one. Ignore that computed difference.
    ignore_changes = [ami, associate_public_ip_address]
  }
}

resource "aws_eip" "runtime" {
  domain = "vpc"

  tags = {
    Name = "controlpoint-labs-runtime"
  }
}

resource "aws_eip_association" "runtime" {
  allocation_id = aws_eip.runtime.id
  instance_id   = aws_instance.runtime.id
}
