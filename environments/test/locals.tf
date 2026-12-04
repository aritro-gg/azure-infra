locals {
  tags = {
    project     = "azure-clickops-blast-radius-poc"
    environment = "test"
    owner       = "temporary-lab"
    cost_guard  = "delete-after-test"
  }
}