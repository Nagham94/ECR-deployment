locals {
  ecr_service_name = "Amazon EC2 Container Registry (ECR)"
  alert_steps      = [50, 80, 100]
}

resource "aws_budgets_budget" "ecr_cost" {
  name         = "ecr-phase2-monthly-cost"
  budget_type  = "COST"
  limit_amount = var.ecr_monthly_cost_usd
  limit_unit   = "USD"
  time_unit    = "MONTHLY"

  cost_filter {
    name   = "Service"
    values = [local.ecr_service_name]
  }

  dynamic "notification" {
    for_each = local.alert_steps
    content {
      comparison_operator        = "GREATER_THAN"
      threshold                  = notification.value
      threshold_type             = "PERCENTAGE"
      notification_type          = "ACTUAL"
      subscriber_email_addresses = var.alert_emails
    }
  }

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 100
    threshold_type             = "PERCENTAGE"
    notification_type          = "FORECASTED"
    subscriber_email_addresses = var.alert_emails
  }
}

resource "aws_budgets_budget" "ecr_data_transfer" {
  name         = "ecr-phase2-data-transfer-out-gb"
  budget_type  = "USAGE"
  limit_amount = var.ecr_transfer_limit_gb
  limit_unit   = "GB"
  time_unit    = "MONTHLY"

  # Service is supported for COST budgets, but not for USAGE budgets.
  cost_filter {
    name   = "UsageType"
    values = ["EUC1-DataTransfer-Out-Bytes"]
  }

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 80
    threshold_type             = "PERCENTAGE"
    notification_type          = "ACTUAL"
    subscriber_email_addresses = var.alert_emails
  }
  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 100
    threshold_type             = "PERCENTAGE"
    notification_type          = "ACTUAL"
    subscriber_email_addresses = var.alert_emails
  }
}

resource "aws_budgets_budget" "ecr_storage" {
  name         = "ecr-phase2-storage-gb-month"
  budget_type  = "USAGE"
  limit_amount = var.ecr_storage_limit_gb
  limit_unit   = "GB-Mo"
  time_unit    = "MONTHLY"

  # Usage budgets cannot combine this with a Service filter. Confirm this
  # usage type is the ECR storage usage type in Cost Explorer before applying.
  cost_filter {
    name   = "UsageType"
    values = ["EUC1-TimedStorage-ByteHrs"]
  }

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 80
    threshold_type             = "PERCENTAGE"
    notification_type          = "ACTUAL"
    subscriber_email_addresses = var.alert_emails
  }
}

resource "aws_budgets_budget" "ecr_public_transfer" {
  name         = "ecr-public-monthly-transfer-out-gb"
  budget_type  = "USAGE"
  limit_amount = var.ecr_public_transfer_limit_gb
  limit_unit   = "GB"
  time_unit    = "MONTHLY"

  # This usage type identifies ECR Public Internet data transfer and avoids
  # including generic us-east-1 data transfer from unrelated services.
  cost_filter {
    name   = "UsageType"
    values = ["Internet-ECRPublic-Out-Bytes"]
  }

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 80
    threshold_type             = "PERCENTAGE"
    notification_type          = "ACTUAL"
    subscriber_email_addresses = var.alert_emails
  }

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 100
    threshold_type             = "PERCENTAGE"
    notification_type          = "ACTUAL"
    subscriber_email_addresses = var.alert_emails
  }
}
