locals {
  nic_name   = "${var.name}-nic"
  data_disks = { for index, size in var.data_disk_sizes_gb : tostring(index) => size }
}
