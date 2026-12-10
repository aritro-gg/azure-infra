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

Run Terraform through the PowerShell wrapper from the repository root:

```powershell
.\terraform-test.ps1 init
.\terraform-test.ps1 plan
.\terraform-test.ps1 apply
```

Set `subscription_id` in a local `environments/test/terraform.tfvars` file
before planning. Use `terraform.tfvars.example` as a template and do not commit
the populated file or Terraform state. Set `create_vm = true` only for a
temporary test window; compute incurs charges while running.

Terraform authenticates as a dedicated service principal, not your personal
Azure CLI user. The service principal must already exist and have permission
to manage the resources in the selected subscription. For this configuration,
grant it the minimum Azure RBAC role and scope needed; creating the resource
group requires permission at the subscription scope.

For initial setup or credential rotation, run
`.\setup-terraform-sp-auth.ps1` from the repository root. Enter the
service principal's **application/client ID**, **directory/tenant ID**, and
client secret when prompted. The tenant ID identifies the Microsoft Entra
directory; it is not the subscription ID. To create or rotate a client secret,
use the app registration's **Certificates & secrets** page and copy the secret
value when it is created; Azure does not show it again later.

The script saves the client ID and tenant ID, and encrypts the secret with
Windows DPAPI for your Windows user under `%LOCALAPPDATA%`. The credential
files are outside this repository and are not portable to another Windows
user or machine. Do not share or commit them. Anyone running processes as your
Windows user may be able to use the credential.

If PowerShell blocks the scripts because of the execution policy, you can
allow them for the current PowerShell process only:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force
```

This setting is not persistent and must be repeated in a new terminal. If
Group Policy overrides it, ask your administrator to authorize script
execution rather than attempting to override the policy.

The `terraform-test.ps1` wrapper decrypts the secret for the duration of each
Terraform command, passes it through environment variables, and clears those
variables when the command exits. It does not run `az login` or prompt for
credentials each time. Re-run `.\setup-terraform-sp-auth.ps1` if the secret
expires or is rotated.

`IAC_PRINCIPAL_IDS` in the drift-monitoring app should contain the service
principal's **object ID**. Terraform authentication uses the service
principal's **application/client ID**; these are different IDs. Keep this
dedicated identity separate from your personal Portal login.

`.\login-spn.ps1` remains available for an interactive Azure CLI login, but
the Terraform provider is configured not to use Azure CLI authentication.

The environment uses local state, which is excluded from version control.
Preserve and back up the state securely; losing it can leave Terraform unable
to manage existing resources correctly.