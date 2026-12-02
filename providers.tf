# Credentials come from Application Default Credentials (gcloud auth application-default login),
# so no service account key file is created or stored.
provider "google" {
  project        = var.project_id
  region         = var.region
  zone           = var.zone
  default_labels = local.common_labels
}
