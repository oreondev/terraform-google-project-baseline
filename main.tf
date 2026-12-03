terraform {
  required_version = ">= 1.5"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 5.0"
    }
  }
}

data "google_project" "this" {
  project_id = var.project_id
}

# ──────────────────────────────────────────────────────────────────────────────
# APIs
# ──────────────────────────────────────────────────────────────────────────────

resource "google_project_service" "apis" {
  for_each           = toset(var.activate_apis)
  project            = var.project_id
  service            = each.value
  disable_on_destroy = false
}

# ──────────────────────────────────────────────────────────────────────────────
# IAM: additive role → members bindings (never authoritative, so nothing you granted
# in the console is removed).
# ──────────────────────────────────────────────────────────────────────────────

locals {
  iam_pairs = flatten([
    for role, members in var.iam_members : [
      for m in members : { role = role, member = m }
    ]
  ])
}

resource "google_project_iam_member" "this" {
  for_each = { for p in local.iam_pairs : "${p.role}/${p.member}" => p }
  project  = var.project_id
  role     = each.value.role
  member   = each.value.member
}

# ──────────────────────────────────────────────────────────────────────────────
# Logging: retention on the _Default bucket, and audit logs to a locked GCS bucket.
# ──────────────────────────────────────────────────────────────────────────────

resource "google_logging_project_bucket_config" "default" {
  project        = var.project_id
  location       = "global"
  bucket_id      = "_Default"
  retention_days = var.log_retention_days
  depends_on     = [google_project_service.apis]
}

resource "google_storage_bucket" "audit" {
  count                       = var.audit_log_bucket_name != null ? 1 : 0
  project                     = var.project_id
  name                        = var.audit_log_bucket_name
  location                    = var.audit_log_bucket_location
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"
  force_destroy               = false

  retention_policy {
    retention_period = var.audit_log_retention_days * 86400
    is_locked        = var.audit_log_bucket_lock
  }

  lifecycle_rule {
    condition {
      age = var.audit_log_retention_days
    }
    action {
      type = "Delete"
    }
  }
  labels = var.labels
}

resource "google_logging_project_sink" "audit" {
  count                  = var.audit_log_bucket_name != null ? 1 : 0
  project                = var.project_id
  name                   = "audit-logs-to-gcs"
  destination            = "storage.googleapis.com/${google_storage_bucket.audit[0].name}"
  filter                 = "logName:\"cloudaudit.googleapis.com\""
  unique_writer_identity = true
}

resource "google_storage_bucket_iam_member" "sink_writer" {
  count  = var.audit_log_bucket_name != null ? 1 : 0
  bucket = google_storage_bucket.audit[0].name
  role   = "roles/storage.objectCreator"
  member = google_logging_project_sink.audit[0].writer_identity
}

# ──────────────────────────────────────────────────────────────────────────────
# Budget and alerting
# ──────────────────────────────────────────────────────────────────────────────

resource "google_monitoring_notification_channel" "email" {
  for_each     = toset(var.alert_emails)
  project      = var.project_id
  display_name = "Baseline alerts: ${each.value}"
  type         = "email"
  labels = {
    email_address = each.value
  }
  depends_on = [google_project_service.apis]
}

resource "google_billing_budget" "this" {
  count           = var.billing_account != null ? 1 : 0
  billing_account = var.billing_account
  display_name    = "${var.project_id} monthly budget"

  budget_filter {
    projects = ["projects/${data.google_project.this.number}"]
  }

  amount {
    specified_amount {
      currency_code = var.budget_currency_code
      units         = tostring(var.monthly_budget)
    }
  }

  dynamic "threshold_rules" {
    for_each = toset([for t in var.budget_thresholds : tostring(t)])
    content {
      threshold_percent = tonumber(threshold_rules.value) / 100
      spend_basis       = "CURRENT_SPEND"
    }
  }

  threshold_rules {
    threshold_percent = 1.0
    spend_basis       = "FORECASTED_SPEND"
  }

  all_updates_rule {
    monitoring_notification_channels = [for c in google_monitoring_notification_channel.email : c.id]
    disable_default_iam_recipients   = true
  }
}

# A first alert policy so the channels are exercised: sustained high CPU on any VM.
resource "google_monitoring_alert_policy" "vm_cpu" {
  count        = var.enable_default_alerts ? 1 : 0
  project      = var.project_id
  display_name = "VM CPU above 90% for 15 minutes"
  combiner     = "OR"

  conditions {
    display_name = "cpu utilization"
    condition_threshold {
      filter          = "resource.type = \"gce_instance\" AND metric.type = \"compute.googleapis.com/instance/cpu/utilization\""
      comparison      = "COMPARISON_GT"
      threshold_value = 0.9
      duration        = "900s"
      aggregations {
        alignment_period   = "300s"
        per_series_aligner = "ALIGN_MEAN"
      }
    }
  }

  notification_channels = [for c in google_monitoring_notification_channel.email : c.id]
  depends_on            = [google_project_service.apis]
}

# ──────────────────────────────────────────────────────────────────────────────
# Essential contacts: who Google emails about security, billing and technical events.
# ──────────────────────────────────────────────────────────────────────────────

resource "google_essential_contacts_contact" "this" {
  for_each                            = toset(var.essential_contacts)
  parent                              = "projects/${var.project_id}"
  email                               = each.value
  language_tag                        = "en"
  notification_category_subscriptions = ["SECURITY", "BILLING", "TECHNICAL", "SUSPENSION"]
  depends_on                          = [google_project_service.apis]
}

output "project_number" {
  value = data.google_project.this.number
}

output "audit_log_bucket" {
  value = var.audit_log_bucket_name != null ? google_storage_bucket.audit[0].name : null
}

output "notification_channel_ids" {
  value = [for c in google_monitoring_notification_channel.email : c.id]
}
