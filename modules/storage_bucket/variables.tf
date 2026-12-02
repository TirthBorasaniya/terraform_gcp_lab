variable "name" {
  description = "Globally unique bucket name."
  type        = string
}

variable "location" {
  description = "Bucket location (region)."
  type        = string
}

variable "o_force_destroy" {
  description = "Allow destroying the bucket while it still holds objects."
  type        = bool
}

variable "lifecycle_delete_age_days" {
  description = "Delete objects after this many days."
  type        = number
}

variable "noncurrent_versions_to_keep" {
  description = "Older versions of each object to keep."
  type        = number
}
