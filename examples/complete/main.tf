terraform {
  required_version = ">= 1.5"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 5.0"
    }
  }
}

provider "google" {
  project = "my-product-prod"
  region  = "europe-west2"
}

module "baseline" {
  source = "../../"

  project_id = "my-product-prod"

  iam_members = {
    "roles/viewer"               = ["group:engineering@example.com"]
    "roles/logging.viewer"       = ["group:engineering@example.com"]
    "roles/monitoring.viewer"    = ["group:engineering@example.com"]
    "roles/container.developer"  = ["group:platform@example.com"]
    "roles/iam.securityReviewer" = ["group:security@example.com"]
  }

  log_retention_days       = 90
  audit_log_bucket_name    = "my-product-prod-audit-logs"
  audit_log_retention_days = 400

  alert_emails       = ["platform@example.com"]
  essential_contacts = ["platform@example.com"]

  billing_account = "012345-6789AB-CDEF01"
  monthly_budget  = 2000
}

output "project_number" {
  value = module.baseline.project_number
}
