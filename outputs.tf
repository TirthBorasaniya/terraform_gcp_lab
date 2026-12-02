output "vm_name" {
  description = "Name of the VM."
  value       = module.vm.name
}

output "vm_zone" {
  description = "Zone of the VM."
  value       = module.vm.zone
}

output "vm_internal_ip" {
  description = "Internal IP of the VM (it has no external IP)."
  value       = module.vm.internal_ip
}

output "vm_service_account" {
  description = "Service account the VM runs as."
  value       = google_service_account.vm.email
}

output "bucket_name" {
  description = "Name of the data bucket."
  value       = module.data_bucket.name
}

output "bucket_url" {
  description = "gs:// URL of the data bucket."
  value       = module.data_bucket.url
}

output "heartbeat_prefix" {
  description = "Object prefix the VM writes heartbeats under."
  value       = local.heartbeat_prefix
}

output "network_name" {
  description = "Name of the lab VPC."
  value       = module.network.network_name
}

output "ssh_command" {
  description = "SSH into the VM through the IAP tunnel."
  value       = "gcloud compute ssh ${module.vm.name} --zone ${module.vm.zone} --tunnel-through-iap --project ${var.project_id}"
}

output "security_summary" {
  description = "Security-relevant settings, used by the tests and the README."
  value = {
    vm_external_ips           = module.vm.external_ip_count
    vm_secure_boot            = module.vm.secure_boot
    vm_oslogin                = module.vm.oslogin_enabled
    bucket_uniform_access     = module.data_bucket.uniform_bucket_level_access
    bucket_public_access      = module.data_bucket.public_access_prevention
    bucket_versioning         = module.data_bucket.versioning_enabled
    bucket_lifecycle_rules    = module.data_bucket.lifecycle_rule_count
    vpc_auto_subnets          = module.network.auto_create_subnetworks
    subnet_private_google_api = module.network.private_google_access
    ssh_allowed_source_ranges = module.network.ssh_source_ranges
    vm_service_account_role   = google_storage_bucket_iam_member.vm_object_creator.role
  }
}

output "cost_summary" {
  description = "Settings that decide whether the VM stays in the free tier."
  value = {
    machine_type    = module.vm.machine_type
    boot_disk_gb    = module.vm.boot_disk_size_gb
    boot_disk_type  = var.boot_disk_type
    region          = var.region
    free_tier_guard = var.o_enforce_free_tier
  }
}

output "common_labels" {
  description = "Labels applied to every resource through the provider's default_labels."
  value       = local.common_labels
}
