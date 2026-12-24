module "resource_group" {
  source = "../resource-group"

  name     = "${var.prefix}-rg"
  location = var.location
  tags     = var.tags
}

module "vnet" {
  source = "../vnet"

  name                = "${var.prefix}-vnet"
  location            = module.resource_group.location
  resource_group_name = module.resource_group.name
  address_space       = var.vnet_address_space
  tags                = var.tags
}

module "nsg" {
  source = "../nsg"

  name                = "${var.prefix}-nsg-app"
  location            = module.resource_group.location
  resource_group_name = module.resource_group.name
  rules               = var.nsg_rules
  tags                = var.tags
}

module "subnet" {
  source = "../subnet"

  name                 = "${var.prefix}-subnet-app"
  resource_group_name  = module.resource_group.name
  virtual_network_name = module.vnet.name
  address_prefixes     = [var.subnet_address_prefix]
  associate_nsg        = true
  nsg_id               = module.nsg.id
}

module "public_ip" {
  source = "../public-ip"

  name                = "${var.prefix}-pip-linux"
  location            = module.resource_group.location
  resource_group_name = module.resource_group.name
  tags                = var.tags
}
