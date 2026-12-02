# Terraform and provider versions are pinned so a new release cannot silently change behavior.
# The GCS backend is configured at init time with -backend-config=backend.hcl.
terraform {
  required_version = ">= 1.7.0, < 2.0.0"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 6.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }

  backend "gcs" {}
}
