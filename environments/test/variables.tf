variable "subscription_id" {
  description = "Azure subscription ID used for this lab."
  type        = string
}

variable "location" {
  description = "Azure region. Choose a region where B-series VMs are available if enabling the VM."
  type        = string
  default     = "centralindia"
}

variable "prefix" {
  description = "Short resource-name prefix; use lowercase letters and numbers."
  type        = string
  default     = "cbpoc"
}

variable "create_vm" {
  description = "Creates one small Linux VM and NIC. Keep false for the lowest-cost test."
  type        = bool
  default     = false
}

variable "vm_size" {
  description = "Small burstable Linux VM size. Compute is billed while running."
  type        = string
  default     = "Standard_B1s"
}

variable "admin_username" {
  type    = string
  default = "labadmin"
}

variable "ssh_public_key_path" {
  description = "Path to an existing SSH public key. Required only when create_vm=true."
  type        = string
  default     = "~/.ssh/id_rsa.pub"
}