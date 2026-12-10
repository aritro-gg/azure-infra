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

Terraform authenticates as a dedicated service principal, not your personal
Azure CLI user. From the repository root, run `.\setup-terraform-sp-auth.ps1`
once. Enter the service principal's application/client ID, tenant ID, and
client secret when prompted. The secret is saved encrypted with Windows DPAPI
for your Windows user under `%LOCALAPPDATA%`; it is not written to this
repository. Do not share the secret or copy the encrypted file to another
account or machine. Anyone running processes as your Windows user can
potentially use the credential while it is loaded.

Run Terraform through `.\terraform-test.ps1`, for example:

```powershell
.\terraform-test.ps1 init
.\terraform-test.ps1 plan
.\terraform-test.ps1 apply
```

The wrapper decrypts the secret for the duration of each Terraform command,
passes it through environment variables, and clears those variables when the
command exits. It does not run `az login` or prompt for credentials on each
Terraform command. The service principal must have the required access to the
subscription in `terraform.tfvars`. Re-run
`.\setup-terraform-sp-auth.ps1` if the secret expires or is rotated.

`IAC_PRINCIPAL_IDS` in the drift-monitoring app should contain the service
principal's **object ID**. Terraform authentication uses the service
principal's **application/client ID**; these are different IDs. Keep this
dedicated identity separate from your personal Portal login.

`.\login-spn.ps1` remains available for an interactive Azure CLI login, but
the Terraform provider is configured not to use Azure CLI authentication.

The environment uses local state, which is excluded from version control.
Preserve and back up the state securely; losing it can leave Terraform unable
to manage existing resources correctly.