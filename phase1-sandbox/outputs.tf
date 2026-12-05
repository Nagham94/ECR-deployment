output "test_pull_role_arn" {
  value = aws_iam_role.test_pull.arn
}

output "account_id" {
  value = local.account_id
}
output "labs_runtime_session_permission_set_arn" {
  description = "IAM Identity Center permission set ARN for scoped labs runtime Session Manager access."
  value       = aws_ssoadmin_permission_set.labs_runtime_session.arn
}
