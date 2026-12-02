output "network_id" {
  description = "ID of the VPC."
  value       = google_compute_network.this.id
}

output "network_name" {
  description = "Name of the VPC."
  value       = google_compute_network.this.name
}

output "subnetwork_id" {
  description = "ID of the subnet."
  value       = google_compute_subnetwork.this.id
}

output "private_google_access" {
  description = "Whether Private Google Access is enabled on the subnet."
  value       = google_compute_subnetwork.this.private_ip_google_access
}

output "auto_create_subnetworks" {
  description = "Whether the VPC creates subnets automatically."
  value       = google_compute_network.this.auto_create_subnetworks
}

output "ssh_source_ranges" {
  description = "Source ranges allowed to reach port 22; empty when the rule is disabled."
  value       = flatten([for rule in google_compute_firewall.iap_ssh : tolist(rule.source_ranges)])
}
