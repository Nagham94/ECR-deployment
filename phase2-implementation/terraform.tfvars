region        = "eu-central-1"
github_org    = "controlpoint-io"
github_org_id = "290781711"
github_repositories = [
  "sentry360-lab-plc",
  "sentry360-lab-hmi",
  "sentry360-lab-ids",
  "sentry360-lab-collector",
  "sentry360-lab-router",
  "sentry360-lab-pentest",
]
github_repository_ids = {
  "sentry360-lab-plc"       = "1470723497"
  "sentry360-lab-hmi"       = "1470723583"
  "sentry360-lab-ids"       = "1470723668"
  "sentry360-lab-collector" = "1470723750"
  "sentry360-lab-router"    = "1470723849"
  "sentry360-lab-pentest"   = "1470723930"
}
create_github_oidc_provider  = false
alert_emails                 = ["N.Fathy@control-point.io", "A.Shaaban@control-point.io"]
ecr_monthly_cost_usd         = "30"
ecr_transfer_limit_gb        = "300"
ecr_storage_limit_gb         = "50"
ecr_public_transfer_limit_gb = "500"
