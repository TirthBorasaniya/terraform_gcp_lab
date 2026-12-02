variable "name" {
  description = "Base name for the network resources."
  type        = string
}

variable "region" {
  description = "Region of the subnet."
  type        = string
}

variable "subnet_cidr" {
  description = "IPv4 range of the subnet."
  type        = string
}

variable "o_allow_iap_ssh" {
  description = "Create a firewall rule allowing SSH from Google's IAP range only."
  type        = bool
}

variable "ssh_target_tag" {
  description = "Network tag of instances the SSH rule applies to."
  type        = string
}
