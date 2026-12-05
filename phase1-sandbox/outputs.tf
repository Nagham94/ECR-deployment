output "test_pull_role_arn" {
  value = aws_iam_role.test_pull.arn
}

output "account_id" {
  value = local.account_id
}
