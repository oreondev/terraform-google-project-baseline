# terraform-google-project-baseline

[![Terraform Registry](https://img.shields.io/badge/registry-oreondev%2Fproject--baseline%2Fgoogle-7B42BC?logo=terraform)](https://registry.terraform.io/modules/oreondev/project-baseline/google)

The things every Google Cloud project should have before the first workload lands, in one module: the right APIs enabled, group-based IAM, log retention, audit logs in a bucket that cannot be quietly emptied, a budget with alerts, a first alert policy that proves the notification channel works, and essential contacts so Google's security and billing emails reach a human.

It is deliberately small. It does not create projects (use a project factory or `google_project` for that), does not touch organisation policies, and never removes IAM bindings it did not create.

## What it does

| Area | Resources |
|---|---|
| APIs | `google_project_service` for logging, monitoring, resource manager, IAM, budgets, essential contacts, storage (extend `activate_apis`) |
| IAM | `google_project_iam_member` for every role → member pair in `iam_members` (additive) |
| Logging | `_Default` bucket retention; optional GCS bucket + sink for Cloud Audit Logs with a retention policy (lockable) and public access prevention |
| Budget | `google_billing_budget` scoped to the project, current-spend thresholds plus a 100% forecast alert, emails only to your channels |
| Alerting | Email notification channels; a starter alert policy (VM CPU > 90% for 15 min) you can replace |
| Contacts | `google_essential_contacts_contact` for security, billing, technical and suspension notices |

## Usage

```hcl
module "baseline" {
  source     = "oreondev/project-baseline/google"
  version    = "~> 0.1"
  project_id = "my-product-prod"

  iam_members = {
    "roles/viewer"              = ["group:engineering@example.com"]
    "roles/container.developer" = ["group:platform@example.com"]
  }

  audit_log_bucket_name = "my-product-prod-audit-logs"
  alert_emails          = ["platform@example.com"]
  essential_contacts    = ["platform@example.com"]
  billing_account       = "012345-6789AB-CDEF01"
  monthly_budget        = 2000
}
```

The principal running Terraform needs project editor (or the specific roles) on the project, `roles/billing.costsManager` on the billing account for the budget, and the Billing Budget API enabled where Terraform runs.

## Decisions worth making on purpose

- **Groups, not users**, in `iam_members`. Google Workspace or Cloud Identity groups are free and make access reviews possible.
- **Audit log bucket lock** (`audit_log_bucket_lock = true`) makes the retention policy permanent. Good for compliance, irreversible for the bucket; leave it false until you are sure of the retention period.
- **Log retention** at 90 days keeps Cloud Logging cost predictable; the audit sink keeps the compliance copy for longer and cheaper.
- **Budget** emails go only to `alert_emails`; billing admins are not spammed by default (`disable_default_iam_recipients`).

## Validation

`terraform fmt -check`, `init -backend=false` and `validate` on the example run in CI. `tflint` and `trivy config` run as well; HIGH and CRITICAL findings fail the build, and the one accepted finding (if any) carries a `trivy:ignore` comment with its reason.

## Why

We build this into every Google Cloud engagement because the first incident on a new project is usually "nobody knew": no budget alert, no audit trail, no contact email. The [Google Cloud best practices checklist](https://www.oreonit.com/google-cloud-best-practices-checklist/) and our [Google Cloud consulting](https://www.oreonit.com/google-cloud-platform-gcp-consultancy-services/) cover what comes after the baseline.

## Licence

MIT. Maintained by [Oreon IT](https://www.oreonit.com/), a Google Cloud Partner.
