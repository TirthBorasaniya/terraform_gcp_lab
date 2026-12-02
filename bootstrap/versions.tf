# The bootstrap stack keeps its own small state locally: it creates the bucket that every other
# stack stores its state in, so it cannot use that bucket itself.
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
}

provider "google" {
  project = var.project_id
  region  = var.region
  default_labels = {
    managed_by = "terraform"
    lab        = "ie7374-terraform"
    purpose    = "terraform-state"
  }
}
