output "state_bucket" {
  description = "Name of the bucket holding Terraform state."
  value       = google_storage_bucket.state.name
}

output "backend_config" {
  description = "Contents for backend.hcl in the repository root."
  value       = "bucket = \"${google_storage_bucket.state.name}\"\nprefix = \"terraform-lab/state\"\n"
}

output "versioning_enabled" {
  description = "Whether state versioning is enabled."
  value       = google_storage_bucket.state.versioning[0].enabled
}

output "public_access_prevention" {
  description = "Public access prevention on the state bucket."
  value       = google_storage_bucket.state.public_access_prevention
}
