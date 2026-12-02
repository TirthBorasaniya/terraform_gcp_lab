# Dedicated VPC instead of the default network, which allows SSH and RDP from anywhere.
resource "google_compute_network" "this" {
  name                    = "${var.name}-vpc"
  auto_create_subnetworks = false
  routing_mode            = "REGIONAL"
}

# Private Google Access lets the VM reach Cloud Storage without an external IP.
resource "google_compute_subnetwork" "this" {
  name                     = "${var.name}-subnet"
  region                   = var.region
  network                  = google_compute_network.this.id
  ip_cidr_range            = var.subnet_cidr
  private_ip_google_access = true
}

# 35.235.240.0/20 is the source range of Identity-Aware Proxy TCP forwarding.
resource "google_compute_firewall" "iap_ssh" {
  count = var.o_allow_iap_ssh ? 1 : 0

  name          = "${var.name}-allow-iap-ssh"
  network       = google_compute_network.this.id
  direction     = "INGRESS"
  source_ranges = ["35.235.240.0/20"]
  target_tags   = [var.ssh_target_tag]

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }
}
