# Azure infrastructure (Terraform)

This repository manages a small Azure test environment used to exercise
networking and Azure Portal (ClickOps) drift scenarios.

## Current provisioned state

The inventory below is based on the local Terraform state in
`environments/test/terraform.tfstate`. That state file is ignored by Git and
is not included in the repository, so this is a record of the state available
in the current workspace, not a live query of Azure. Refresh and review a
Terraform plan before relying on it as the current Azure inventory.

| Resource | Azure name | Configuration |
| --- | --- | --- |
| Resource group | `cbpoc-rg` | `centralindia` |
| Virtual network | `cbpoc-vnet` | `10.20.0.0/16` |
| Subnet | `cbpoc-subnet-app` | `cbpoc-subnet-app`, `10.20.1.0/24` |
| Network security group | `cbpoc-nsg-app` | Associated with the application subnet |

The application subnet's NSG has these configured rules:

| Priority | Direction | Protocol / port | Access | Source | Destination |
| --- | --- | --- | --- | --- | --- |
| 200 | Inbound | TCP / 443 | Allow | `VirtualNetwork` | `10.20.1.0/24` |
| 112 | Outbound | TCP / 443 | Allow | Any | `Internet` |

No VM or network interface is present in the recorded state. VM creation is
disabled by default (`create_vm = false`). The optional VM uses Ubuntu 22.04,
an SSH public key, and a 30 GiB Standard_LRS OS disk. The configuration does
not create a public IP, Bastion, NAT Gateway, or Load Balancer.

## Repository layout

- `environments/test/` contains the test environment's provider, variables,
  resources, outputs, and local Terraform state.
- `modules/network/` is reserved for network module code; the test environment
  currently declares its resources directly in `main.tf`.

## Terraform workflow

Run these commands from the repository root:

```shell
terraform -chdir=environments/test init
terraform -chdir=environments/test plan
terraform -chdir=environments/test apply
```

Set `subscription_id` in a local `environments/test/terraform.tfvars` file
before planning. Use `terraform.tfvars.example` as a template and do not commit
the populated file or Terraform state. Set `create_vm = true` only for a
temporary test window; compute incurs charges while running.

The environment uses local state, which is excluded from version control.
Preserve and back up the state securely; losing it can leave Terraform unable
to manage existing resources correctly.