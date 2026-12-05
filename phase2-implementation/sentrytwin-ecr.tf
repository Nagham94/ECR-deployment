locals {
  sentrytwin_components = ["cloud-api", "cloud-web", "cloud-keycloak"]
}

resource "aws_ecr_repository" "sentrytwin" {
  for_each = toset(local.sentrytwin_components)

  name                 = "controlpoint/${each.key}"
  image_tag_mutability = "IMMUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "AES256"
  }
}

resource "aws_ecr_lifecycle_policy" "sentrytwin" {
  for_each = aws_ecr_repository.sentrytwin

  repository = each.value.name
  policy = jsonencode({
    rules = [{
      rulePriority = 1
      description  = "Keep the most recent 10 images"
      selection = {
        tagStatus   = "any"
        countType   = "imageCountMoreThan"
        countNumber = 10
      }
      action = {
        type = "expire"
      }
    }]
  })
}
