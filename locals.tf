locals {
  prefix = "${var.workload}-${var.environment}"

  tags = {
    workload    = var.workload
    environment = var.environment
    owner       = var.owner
    cost_center = var.cost_center
    managed_by  = "terraform"
  }

  nsg_rules = [
    {
      name                       = "allow-admin-ssh"
      priority                   = 100
      direction                  = "Inbound"
      access                     = "Allow"
      protocol                   = "Tcp"
      destination_port_range     = "22"
      source_address_prefix      = var.admin_source_cidr
      destination_address_prefix = "*"
    },
    {
      name                       = "deny-vnet-https-inbound"
      priority                   = 200
      direction                  = "Inbound"
      access                     = "Deny"
      protocol                   = "Tcp"
      destination_port_range     = "443"
      source_address_prefix      = "VirtualNetwork"
      destination_address_prefix = var.subnet_address_prefix
    },
    {
      name                       = "allow-https-outbound"
      priority                   = 200
      direction                  = "Outbound"
      access                     = "Allow"
      protocol                   = "Tcp"
      source_port_range          = "*"
      destination_port_range     = "443"
      source_address_prefix      = "*"
      destination_address_prefix = "Internet"
    }
  ]

  storage_account_name = coalesce(
    var.storage_account_name,
    "${var.workload}${var.environment}st${substr(sha1(var.subscription_id), 0, 8)}"
  )
}
