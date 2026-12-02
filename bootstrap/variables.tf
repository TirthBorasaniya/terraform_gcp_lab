variable "project_id" {
  description = "GCP project ID."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{4,28}[a-z0-9]$", var.project_id))
    error_message = "project_id must be 6 to 30 characters: lowercase letters, digits, and hyphens, starting with a letter."
  }
}

variable "region" {
  description = "Region of the state bucket."
  type        = string
  default     = "us-central1"
}

variable "state_versions_to_keep" {
  description = "Older versions of each state file kept for recovery."
  type        = number
  default     = 10

  validation {
    condition     = var.state_versions_to_keep >= 1
    error_message = "state_versions_to_keep must be at least 1."
  }
}

variable "o_force_destroy" {
  description = "Allow destroying the state bucket while it holds state files; true so the lab can be torn down completely."
  type        = bool
  default     = true
}
