variable "name" {
  description = "Instance name."
  type        = string
}

variable "zone" {
  description = "Zone of the instance."
  type        = string
}

variable "machine_type" {
  description = "Machine type."
  type        = string
}

variable "boot_image" {
  description = "Boot image."
  type        = string
}

variable "boot_disk_size_gb" {
  description = "Boot disk size in GB."
  type        = number
}

variable "boot_disk_type" {
  description = "Boot disk type."
  type        = string
}

variable "subnetwork_id" {
  description = "Subnet to attach the instance to."
  type        = string
}

variable "service_account_email" {
  description = "Service account the instance runs as."
  type        = string
}

variable "network_tags" {
  description = "Network tags, used by firewall rules."
  type        = list(string)
}

variable "startup_script" {
  description = "Script run at every boot."
  type        = string
}
