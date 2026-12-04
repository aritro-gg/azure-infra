output "resource_group_name" {
  value = azurerm_resource_group.test.name
}

output "vnet_id" {
  value = azurerm_virtual_network.test.id
}

output "subnet_id" {
  value = azurerm_subnet.app.id
}

output "nsg_id" {
  value = azurerm_network_security_group.app.id
}

output "vm_id" {
  value = var.create_vm ? azurerm_linux_virtual_machine.vm[0].id : null
}

output "nic_id" {
  value = var.create_vm ? azurerm_network_interface.vm[0].id : null
}