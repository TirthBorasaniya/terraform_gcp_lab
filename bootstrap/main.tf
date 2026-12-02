resource "google_project_service" "storage" {
  service            = "storage.googleapis.com"
  disable_on_destroy = false
}

resource "random_id" "suffix" {
  byte_length = 3
}

# Versioned so every state change can be recovered; the GCS backend also locks state during
# plan and apply, so two runs cannot corrupt it.
resource "google_storage_bucket" "state" {
  name                        = "${var.project_id}-tfstate-${random_id.suffix.hex}"
  location                    = var.region
  storage_class               = "STANDARD"
  force_destroy               = var.o_force_destroy
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"

  versioning {
    enabled = true
  }

  lifecycle_rule {
    condition {
      num_newer_versions = var.state_versions_to_keep
      with_state         = "ARCHIVED"
    }
    action {
      type = "Delete"
    }
  }

  depends_on = [google_project_service.storage]
}
