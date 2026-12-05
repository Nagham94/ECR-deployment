# Phase 1 ECR sandbox

Terraform creates an IAM Identity Center permission set with ECR access scoped to `controlpoint-test/*`, an explicit deny for account-level changes, and a monthly USD 10 ECR budget alert at 80% actual spend. ECR and the budget use `region`; IAM Identity Center uses `sso_region`.

## Use

1. Copy `terraform.tfvars.example` to `terraform.tfvars`; set the requester’s exact Identity Center UserName and a monitored budget alert email.
2. Configure AWS credentials for the account that owns the IAM Identity Center instance and budget.
3. Confirm the exact ECR service label in Cost Explorer before applying; the configured budget filter uses `Amazon EC2 Container Registry (ECR)`.
4. Run `terraform init`, `terraform plan`, and `terraform apply` from `phase1-sandbox`.

Assigning the permission set to users or groups and provisioning it to an AWS account are separate IAM Identity Center operations. A budget notification reports spend; it does not cap or stop charges.
