variable "project_id" {
  description = "ID of the existing project to configure. The module does not create the project."
  type        = string
}

variable "activate_apis" {
  description = "APIs to enable. The defaults cover logging, monitoring, budgets and essential contacts."
  type        = list(string)
  default = [
    "logging.googleapis.com",
    "monitoring.googleapis.com",
    "cloudresourcemanager.googleapis.com",
    "serviceusage.googleapis.com",
    "iam.googleapis.com",
    "billingbudgets.googleapis.com",
    "essentialcontacts.googleapis.com",
    "storage.googleapis.com",
  ]
}

variable "iam_members" {
  description = "Additive bindings: role → members, e.g. { \"roles/viewer\" = [\"group:eng@example.com\"] }. Use groups, not users."
  type        = map(list(string))
  default     = {}
}

variable "log_retention_days" {
  description = "Retention for the _Default log bucket (1–3650)."
  type        = number
  default     = 90
}

variable "audit_log_bucket_name" {
  description = "Create this GCS bucket and sink Cloud Audit Logs to it. null = skip."
  type        = string
  default     = null
}

variable "audit_log_bucket_location" {
  description = "Location of the audit log bucket (a multi-region such as EU or US, or a region)."
  type        = string
  default     = "EU"
}

variable "audit_log_retention_days" {
  description = "Objects are retained (retention policy) and then deleted after this many days."
  type        = number
  default     = 400
}

variable "audit_log_bucket_lock" {
  description = "Lock the retention policy. Irreversible: the bucket cannot be deleted until every object has aged out."
  type        = bool
  default     = false
}

variable "alert_emails" {
  description = "Emails for monitoring notification channels (budget and alert policies)."
  type        = list(string)
  default     = []
}

variable "billing_account" {
  description = "Billing account ID. null = no budget."
  type        = string
  default     = null
}

variable "monthly_budget" {
  description = "Monthly budget amount for the project, in budget_currency_code."
  type        = number
  default     = 1000
}

variable "budget_currency_code" {
  description = "Currency of the budget. It must match the billing account currency."
  type        = string
  default     = "USD"
}

variable "budget_thresholds" {
  description = "Percentages of the budget at which to alert on current spend (a 100% forecast alert is always added)."
  type        = list(number)
  default     = [50, 80, 100]
}

variable "enable_default_alerts" {
  description = "Create the starter alert policy (VM CPU > 90% for 15 minutes)."
  type        = bool
  default     = true
}

variable "essential_contacts" {
  description = "Emails Google notifies about security, billing, technical and suspension events for this project."
  type        = list(string)
  default     = []
}

variable "labels" {
  description = "Labels added to the audit log bucket."
  type        = map(string)
  default     = {}
}
