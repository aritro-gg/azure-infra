output "resource_group_name" {
  value = module.resource_group.name
}

output "vnet_id" {
  value = module.vnet.id
}

output "subnet_id" {
  value = module.subnet.id
}

output "nsg_id" {
  value = module.nsg.id
}

output "linux_vm_name" {
  value = module.linux_vm.name
}

output "linux_vm_private_ip" {
  value = module.linux_vm.private_ip
}

output "linux_vm_public_ip" {
  value = module.public_ip.ip_address
}

output "windows_vm_name" {
  value = module.windows_vm.name
}

output "windows_vm_private_ip" {
  value = module.windows_vm.private_ip
}

output "storage_account_name" {
  value = module.storage_account.name
}

output "storage_account_primary_blob_endpoint" {
  value = module.storage_account.primary_blob_endpoint
}
