output "instance_id" {
  value = aws_instance.runtime.id
}

output "elastic_ip" {
  description = "Create the DNS A records for all configured hostnames to this address."
  value       = aws_eip.runtime.public_ip
}

output "backup_bucket_name" {
  value = aws_s3_bucket.backups.bucket
}

output "instance_role_arn" {
  value = aws_iam_role.runtime_instance.arn
}

output "abdelrahman_iam_user_arn" {
  value = aws_iam_user.abdelrahman.arn
}

output "app_domain" {
  value = var.app_domain
}

output "keycloak_domain" {
  value = var.keycloak_domain
}

output "api_domain" {
  value = var.api_domain
}

output "github_deploy_role_arn" {
  description = "Deployment role for the immutable API repository main-branch subject."
  value       = local.cloud_repository_ids_ready ? aws_iam_role.github_deploy[0].arn : null
}
