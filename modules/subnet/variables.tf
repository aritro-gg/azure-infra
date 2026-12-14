variable "name" {
  description = "Azure resource name."
  type        = string
}

variable "resource_group_name" {
  description = "Existing resource group name."
  type        = string
}

variable "virtual_network_name" {
  description = "Parent virtual network name."
  type        = string
}

variable "address_prefixes" {
  description = "Subnet CIDR ranges."
  type        = list(string)
}

variable "nsg_id" {
  description = "Optional network security group ID."
  type        = string
  default     = null
}
