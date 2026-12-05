# Phase 1 ECR sandbox

Terraform creates an IAM Identity Center permission set with ECR access scoped to `controlpoint-test/*`, an explicit deny for account-level changes, and a monthly USD 10 ECR budget alert at 80% actual spend. ECR and the budget use `region`; IAM Identity Center uses `sso_region`.

## Use

1. Copy `terraform.tfvars.example` to `terraform.tfvars`; set the requester’s exact Identity Center UserName, the runtime Session Manager recipient’s exact Identity Center UserName, and a monitored budget alert email.
2. Configure AWS credentials for the account that owns the IAM Identity Center instance and budget.
3. Confirm the exact ECR service label in Cost Explorer before applying; the configured budget filter uses `Amazon EC2 Container Registry (ECR)`.
4. Run `terraform init`, `terraform plan`, and `terraform apply` from `phase1-sandbox`.

Terraform assigns the ECR tester permission set and the separate `ControlPointLabsRuntimeSession` permission set to their configured Identity Center users in this account. The runtime permission set grants Session Manager shell and `AWS-StartPortForwardingSession` access only to instance `i-01670b940de33cdef`. A budget notification reports spend; it does not cap or stop charges.
