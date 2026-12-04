output "project_number" {
  value = data.google_project.this.number
}

output "audit_log_bucket" {
  value = var.audit_log_bucket_name != null ? google_storage_bucket.audit[0].name : null
}

output "notification_channel_ids" {
  value = [for c in google_monitoring_notification_channel.email : c.id]
}
