output "name" {
  description = "Instance name."
  value       = google_compute_instance.this.name
}

output "zone" {
  description = "Instance zone."
  value       = google_compute_instance.this.zone
}

output "machine_type" {
  description = "Instance machine type."
  value       = google_compute_instance.this.machine_type
}

output "internal_ip" {
  description = "Internal IP of the instance."
  value       = google_compute_instance.this.network_interface[0].network_ip
}

output "external_ip_count" {
  description = "Number of external IP configurations; zero by design."
  value       = length(google_compute_instance.this.network_interface[0].access_config)
}

output "secure_boot" {
  description = "Whether Shielded VM secure boot is enabled."
  value       = google_compute_instance.this.shielded_instance_config[0].enable_secure_boot
}

output "boot_disk_size_gb" {
  description = "Boot disk size in GB."
  value       = google_compute_instance.this.boot_disk[0].initialize_params[0].size
}

output "oslogin_enabled" {
  description = "Whether OS Login is enforced."
  value       = google_compute_instance.this.metadata["enable-oslogin"] == "TRUE"
}
