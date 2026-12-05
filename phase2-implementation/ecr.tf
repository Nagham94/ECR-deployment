resource "aws_ecr_repository" "lab" {
  for_each             = toset(local.components)
  name                 = "${trimsuffix(local.repo_prefix, "-")}-${each.key}"
  image_tag_mutability = "IMMUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "AES256"
  }
}

# Intentionally no lifecycle policy: untagged multi-architecture manifests and
# OCI signatures must be retained. Do not manage account-level scan settings here.
