locals {
  rules_by_name = { for rule in var.rules : rule.name => rule }
}
