output "repository_urls" {
  description = "URLs of the seven Phase 2 ECR repositories."
  value       = { for component, repository in aws_ecr_repository.lab : component => repository.repository_url }
}

output "ci_push_role_arn" {
  description = "GitHub Actions role ARN for the release workflow."
  value       = aws_iam_role.ci_push.arn
}

output "image_signing_key_arn" {
  description = "KMS key ARN for Cosign image signing."
  value       = aws_kms_key.image_signing.arn
}

output "image_signing_key_alias" {
  description = "KMS alias for Cosign image signing."
  value       = aws_kms_alias.image_signing.name
}

output "licence_signing_key_arn" {
  description = "KMS key ARN for Ed25519 licence signing."
  value       = aws_kms_key.licence_signing.arn
}

output "licence_signing_key_alias" {
  description = "KMS alias for Ed25519 licence signing."
  value       = aws_kms_alias.licence_signing.name
}

output "portal_ecr_public_repository_uri" {
  description = "ECR Public repository URI; uses the account's active registry alias."
  value       = aws_ecrpublic_repository.portal.repository_uri
}

output "portal_ecr_public_registry_alias" {
  description = "Active registry alias used by the ECR Public repository URI."
  value       = split("/", aws_ecrpublic_repository.portal.repository_uri)[1]
}

output "portal_ci_role_arn" {
  description = "GitHub Actions role ARN for publishing the Local Platform image."
  value       = aws_iam_role.portal_ci.arn
}

