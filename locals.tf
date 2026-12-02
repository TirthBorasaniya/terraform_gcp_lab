locals {
  name = "${var.name_prefix}-${var.environment}"

  common_labels = merge(var.extra_labels, {
    environment = var.environment
    managed_by  = "terraform"
    lab         = "ie7374-terraform"
  })

  # the free tier covers one e2-micro VM with a 30 GB standard disk in these regions
  free_tier_regions       = ["us-west1", "us-central1", "us-east1"]
  free_tier_machine_types = ["e2-micro"]
  free_tier_max_disk_gb   = 30

  required_apis = [
    "compute.googleapis.com",
    "iam.googleapis.com",
    "storage.googleapis.com",
  ]

  heartbeat_prefix = "heartbeat/"
}
