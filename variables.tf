variable "project_id" {
  description = "GCP project ID to deploy into."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{4,28}[a-z0-9]$", var.project_id))
    error_message = "project_id must be 6 to 30 characters: lowercase letters, digits, and hyphens, starting with a letter."
  }
}

variable "region" {
  description = "Region for the subnet and bucket."
  type        = string
  default     = "us-central1"
}

variable "zone" {
  description = "Zone for the VM; must be inside region."
  type        = string
  default     = "us-central1-a"
}

variable "environment" {
  description = "Deployment environment, used in names and labels."
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment must be dev, staging, or prod."
  }
}

variable "name_prefix" {
  description = "Prefix for resource names."
  type        = string
  default     = "tf-lab"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,14}$", var.name_prefix))
    error_message = "name_prefix must be 2 to 15 characters: lowercase letters, digits, and hyphens, starting with a letter."
  }
}

variable "machine_type" {
  description = "VM machine type. Only e2-micro is in the free tier."
  type        = string
  default     = "e2-micro"
}

variable "boot_disk_size_gb" {
  description = "Boot disk size in GB. The free tier covers 30 GB of standard disk."
  type        = number
  default     = 10

  validation {
    condition     = var.boot_disk_size_gb >= 10 && var.boot_disk_size_gb <= 100
    error_message = "boot_disk_size_gb must be between 10 and 100."
  }
}

variable "boot_disk_type" {
  description = "Boot disk type. Only pd-standard is in the free tier."
  type        = string
  default     = "pd-standard"

  validation {
    condition     = contains(["pd-standard", "pd-balanced", "pd-ssd"], var.boot_disk_type)
    error_message = "boot_disk_type must be pd-standard, pd-balanced, or pd-ssd."
  }
}

variable "boot_image" {
  description = "Boot image for the VM."
  type        = string
  default     = "debian-cloud/debian-12"
}

variable "subnet_cidr" {
  description = "IPv4 range for the lab subnet."
  type        = string
  default     = "10.10.0.0/24"

  validation {
    condition     = can(cidrhost(var.subnet_cidr, 0))
    error_message = "subnet_cidr must be a valid IPv4 CIDR range, for example 10.10.0.0/24."
  }
}

variable "o_enforce_free_tier" {
  description = "Fail the plan if the VM or its location would leave the GCP free tier."
  type        = bool
  default     = true
}

variable "o_allow_iap_ssh" {
  description = "Create a firewall rule allowing SSH only from Google's IAP tunnel range."
  type        = bool
  default     = true
}

variable "o_force_destroy_bucket" {
  description = "Allow terraform destroy to delete the data bucket even if it holds objects."
  type        = bool
  default     = true
}

variable "lifecycle_delete_age_days" {
  description = "Delete objects in the data bucket after this many days."
  type        = number
  default     = 30

  validation {
    condition     = var.lifecycle_delete_age_days >= 1 && var.lifecycle_delete_age_days <= 3650
    error_message = "lifecycle_delete_age_days must be between 1 and 3650."
  }
}

variable "noncurrent_versions_to_keep" {
  description = "Number of older versions of each object kept in the data bucket."
  type        = number
  default     = 3

  validation {
    condition     = var.noncurrent_versions_to_keep >= 1
    error_message = "noncurrent_versions_to_keep must be at least 1."
  }
}

variable "extra_labels" {
  description = "Additional labels applied to every resource."
  type        = map(string)
  default     = {}

  validation {
    condition = alltrue([
      for key, value in var.extra_labels :
      can(regex("^[a-z][a-z0-9_-]{0,62}$", key)) && can(regex("^[a-z0-9_-]{0,63}$", value))
    ])
    error_message = "Label keys must start with a lowercase letter, and keys and values may only contain lowercase letters, digits, underscores, and hyphens (63 characters at most)."
  }
}
