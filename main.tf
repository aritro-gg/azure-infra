module "resource_group" {
  source = "./modules/resource-group"

  name     = "${var.prefix}-rg"
  location = var.location
  tags     = local.tags
}

module "vnet" {
  source = "./modules/vnet"

  name                = "${var.prefix}-vnet"
  location            = module.resource_group.location
  resource_group_name = module.resource_group.name
  address_space       = ["10.20.0.0/16"]
  tags                = local.tags
}

module "nsg" {
  source = "./modules/nsg"

  name                = "${var.prefix}-nsg-app"
  location            = module.resource_group.location
  resource_group_name = module.resource_group.name
  tags                = local.tags

  rules = [
    {
      name                       = "allow-admin-ssh"
      priority                   = 110
      direction                  = "Inbound"
      access                     = "Allow"
      protocol                   = "Tcp"
      destination_port_range     = "22"
      source_address_prefix      = var.admin_source_cidr
      destination_address_prefix = "*"
    },
    {
      name                       = "deny-vnet-https-inbound"
      priority                   = 100
      direction                  = "Inbound"
      access                     = "Deny"
      protocol                   = "Tcp"
      destination_port_range     = "443"
      source_address_prefix      = "VirtualNetwork"
      destination_address_prefix = "10.20.1.0/24"
    },
    {
      name                       = "allow-test-https-outbound"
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
}

module "subnet" {
  source = "./modules/subnet"

  name                 = "${var.prefix}-subnet-app"
  resource_group_name  = module.resource_group.name
  virtual_network_name = module.vnet.name
  address_prefixes     = ["10.20.1.0/24"]
  nsg_id               = module.nsg.id
}

module "public_ip" {
  source = "./modules/public-ip"

  name                = "${var.prefix}-pip-linux"
  location            = module.resource_group.location
  resource_group_name = module.resource_group.name
  tags                = local.tags
}

module "linux_vm" {
  source = "./modules/linux-vm"

  name                = "${var.prefix}-linux"
  location            = module.resource_group.location
  resource_group_name = module.resource_group.name
  subnet_id           = module.subnet.id
  public_ip_id        = module.public_ip.id
  size                = var.vm_size
  admin_username      = var.admin_username
  ssh_public_key      = file(pathexpand(var.ssh_public_key_path))
  os_disk_size_gb     = 30
  tags                = merge(local.tags, { purpose = "temporary-clickops-test" })
}

module "windows_vm" {
  source = "./modules/windows-vm"

  name                = local.windows_vm_name
  location            = module.resource_group.location
  resource_group_name = module.resource_group.name
  subnet_id           = module.subnet.id
  size                = var.windows_vm_size
  admin_username      = var.windows_admin_username
  admin_password      = var.windows_admin_password
  os_disk_size_gb     = 128
  tags                = merge(local.tags, { purpose = "temporary-clickops-test" })
}

module "storage_account" {
  source = "./modules/storage-account"

  name                = local.storage_account_name
  location            = module.resource_group.location
  resource_group_name = module.resource_group.name
  replication_type    = var.storage_replication_type
  containers          = var.storage_containers
  tags                = local.tags
}
