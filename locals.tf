locals {
  tags = {
    project     = "azure-clickops-blast-radius-poc"
    environment = "test"
    owner       = "temporary-lab"
    cost_guard  = "delete-after-test"
  }

  storage_account_name = coalesce(
    var.storage_account_name,
    "${var.prefix}st${substr(sha1(var.subscription_id), 0, 8)}"
  )

  windows_vm_name = "${var.prefix}-win"
}
