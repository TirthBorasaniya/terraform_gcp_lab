# APIs the lab needs; left enabled on destroy because other work in the project may use them.
resource "google_project_service" "required" {
  for_each = toset(local.required_apis)

  service            = each.value
  disable_on_destroy = false
}

# bucket names are global, so a random suffix avoids collisions with other projects
resource "random_id" "bucket_suffix" {
  byte_length = 3
}

module "network" {
  source = "./modules/network"

  name            = local.name
  region          = var.region
  subnet_cidr     = var.subnet_cidr
  o_allow_iap_ssh = var.o_allow_iap_ssh
  ssh_target_tag  = "${local.name}-ssh"

  depends_on = [google_project_service.required]
}

module "data_bucket" {
  source = "./modules/storage_bucket"

  name                        = "${var.project_id}-${local.name}-data-${random_id.bucket_suffix.hex}"
  location                    = var.region
  o_force_destroy             = var.o_force_destroy_bucket
  lifecycle_delete_age_days   = var.lifecycle_delete_age_days
  noncurrent_versions_to_keep = var.noncurrent_versions_to_keep

  depends_on = [google_project_service.required]
}

# dedicated identity for the VM instead of the default compute service account (Editor)
resource "google_service_account" "vm" {
  account_id   = "${local.name}-vm"
  display_name = "Terraform lab VM (${var.environment})"
  description  = "Runs the lab VM; may only create objects in the lab data bucket."

  depends_on = [google_project_service.required]
}

# the only permission the VM has: create new objects in this one bucket
resource "google_storage_bucket_iam_member" "vm_object_creator" {
  bucket = module.data_bucket.name
  role   = "roles/storage.objectCreator"
  member = "serviceAccount:${google_service_account.vm.email}"
}

module "vm" {
  source = "./modules/compute_vm"

  name                  = "${local.name}-vm"
  zone                  = var.zone
  machine_type          = var.machine_type
  boot_image            = var.boot_image
  boot_disk_size_gb     = var.boot_disk_size_gb
  boot_disk_type        = var.boot_disk_type
  subnetwork_id         = module.network.subnetwork_id
  service_account_email = google_service_account.vm.email
  network_tags          = ["${local.name}-ssh"]
  startup_script = templatefile("${path.module}/templates/startup.sh.tftpl", {
    bucket_name      = module.data_bucket.name
    heartbeat_prefix = local.heartbeat_prefix
    environment      = var.environment
  })

  # the startup script writes to the bucket, so the permission must exist first
  depends_on = [google_storage_bucket_iam_member.vm_object_creator]
}

# Guardrails: plans fail before anything is created if the configuration is inconsistent
# or would leave the free tier. Set o_enforce_free_tier = false to accept the cost.
resource "terraform_data" "location_guardrail" {
  input = { region = var.region, zone = var.zone }

  lifecycle {
    precondition {
      condition     = startswith(var.zone, "${var.region}-")
      error_message = "zone ${var.zone} is not in region ${var.region}."
    }
  }
}

resource "terraform_data" "cost_guardrail" {
  input = {
    machine_type = var.machine_type
    region       = var.region
    disk_size_gb = var.boot_disk_size_gb
    disk_type    = var.boot_disk_type
  }

  lifecycle {
    precondition {
      condition = !var.o_enforce_free_tier || (
        contains(local.free_tier_machine_types, var.machine_type) &&
        contains(local.free_tier_regions, var.region) &&
        var.boot_disk_size_gb <= local.free_tier_max_disk_gb &&
        var.boot_disk_type == "pd-standard"
      )
      error_message = "This configuration leaves the GCP free tier (allowed: e2-micro, a pd-standard disk of at most 30 GB, in us-west1, us-central1, or us-east1). Set o_enforce_free_tier = false to accept the cost."
    }
  }
}
