output "name" {
  description = "Bucket name."
  value       = google_storage_bucket.this.name
}

output "url" {
  description = "gs:// URL of the bucket."
  value       = google_storage_bucket.this.url
}

output "uniform_bucket_level_access" {
  description = "Whether access is controlled by IAM only (no per-object ACLs)."
  value       = google_storage_bucket.this.uniform_bucket_level_access
}

output "public_access_prevention" {
  description = "Public access prevention setting."
  value       = google_storage_bucket.this.public_access_prevention
}

output "versioning_enabled" {
  description = "Whether object versioning is enabled."
  value       = google_storage_bucket.this.versioning[0].enabled
}

output "lifecycle_rule_count" {
  description = "Number of lifecycle rules on the bucket."
  value       = length(google_storage_bucket.this.lifecycle_rule)
}
