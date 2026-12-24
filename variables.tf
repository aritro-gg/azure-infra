variable "subscription_id" {
  description = "Azure subscription ID used for this environment."
  type        = string

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$", var.subscription_id))
    error_message = "subscription_id must be a valid Azure subscription GUID."
  }
}

variable "location" {
  description = "Azure region for all resources."
  type        = string
  default     = "centralindia"
}

variable "prefix" {
  description = "Lowercase alphanumeric naming prefix for all resources and the resource group."
  type        = string
  default     = "cbpoc"

  validation {
    condition     = can(regex("^[a-z0-9]{3,10}$", var.prefix))
    error_message = "prefix must be 3-10 lowercase letters or numbers."
  }
}

variable "workload" {
  description = "Lowercase alphanumeric workload identifier."
  type        = string
  default     = "core"

  validation {
    condition     = can(regex("^[a-z0-9]{2,8}$", var.workload))
    error_message = "workload must be 2-8 lowercase letters or numbers."
  }
}

variable "environment" {
  description = "Environment name."
  type        = string
  default     = "shared"
}

variable "owner" {
  description = "Team or owner tag value."
  type        = string
  default     = "platform-engineering"
}

variable "cost_center" {
  description = "Cost center tag value."
  type        = string
  default     = "engineering"
}

variable "vnet_address_space" {
  description = "Address space for the virtual network."
  type        = list(string)
  default     = ["10.10.0.0/16"]
}

variable "subnet_address_prefix" {
  description = "CIDR prefix for the application subnet."
  type        = string
  default     = "10.10.1.0/24"
}

variable "admin_source_cidr" {
  description = "Trusted CIDR allowed to SSH to the Linux VM."
  type        = string
  default     = "127.0.0.1/32"

  validation {
    condition     = can(cidrhost(var.admin_source_cidr, 0))
    error_message = "admin_source_cidr must be a valid IPv4 or IPv6 CIDR."
  }
}

variable "linux_vm_size" {
  description = "Azure size for the Linux VM."
  type        = string
  default     = "Standard_B2as_v2"
}

variable "linux_admin_username" {
  description = "Administrator username for the Linux VM."
  type        = string
  default     = "azureadmin"
}

variable "linux_admin_password" {
  description = "Linux VM administrator password; provide via TF_VAR_linux_admin_password."
  type        = string
  sensitive   = true

  validation {
    condition = length(var.linux_admin_password) >= 12 && length(compact([
      can(regex("[a-z]", var.linux_admin_password)) ? "lower" : "",
      can(regex("[A-Z]", var.linux_admin_password)) ? "upper" : "",
      can(regex("[0-9]", var.linux_admin_password)) ? "digit" : "",
      can(regex("[^A-Za-z0-9]", var.linux_admin_password)) ? "symbol" : ""
    ])) >= 3
    error_message = "The Linux administrator password must be at least 12 characters and use at least three character types."
  }
}

variable "windows_vm_size" {
  description = "Azure size for the Windows VM."
  type        = string
  default     = "Standard_B2as_v2"
}

variable "windows_admin_username" {
  description = "Administrator username for the Windows VM."
  type        = string
  default     = "azureadmin"
}

variable "windows_admin_password" {
  description = "Windows VM administrator password; provide via TF_VAR_windows_admin_password."
  type        = string
  sensitive   = true

  validation {
    condition = length(var.windows_admin_password) >= 12 && length(compact([
      can(regex("[a-z]", var.windows_admin_password)) ? "lower" : "",
      can(regex("[A-Z]", var.windows_admin_password)) ? "upper" : "",
      can(regex("[0-9]", var.windows_admin_password)) ? "digit" : "",
      can(regex("[^A-Za-z0-9]", var.windows_admin_password)) ? "symbol" : ""
    ])) >= 3
    error_message = "The Windows administrator password must be at least 12 characters and use at least three character types."
  }
}

variable "storage_account_name" {
  description = "Optional globally unique storage account name. When null, defaults to <prefix>store01."
  type        = string
  default     = null

  validation {
    condition     = var.storage_account_name == null || can(regex("^[a-z0-9]{3,24}$", var.storage_account_name))
    error_message = "storage_account_name must contain 3-24 lowercase letters or numbers."
  }
}

variable "storage_replication_type" {
  description = "Storage account replication type."
  type        = string
  default     = "LRS"
}

variable "storage_containers" {
  description = "Private blob containers to create in the storage account."
  type        = list(string)
  default     = []
}
