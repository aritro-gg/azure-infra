# Azure infrastructure (Terraform)

The repository root is the Terraform root module. Running
`.\terraform-test.ps1 plan` or `.\terraform-test.ps1 apply` loads and deploys
the modules wired in [`main.tf`](./main.tf). The configuration currently
invokes every module under `modules/`.

## What gets deployed

With the defaults (`prefix = "cbpoc"`, `location = "centralindia"`), an apply
manages these resources:

| Resource | Default name / configuration |
| --- | --- |
| Resource group | `cbpoc-rg` |
| Virtual network | `cbpoc-vnet`, `10.20.0.0/16` |
| Subnet | `cbpoc-subnet-app`, `10.20.1.0/24` |
| Network security group | `cbpoc-nsg-app`, associated with the subnet |
| NSG rules | Inbound SSH from `admin_source_cidr`; deny inbound TCP/443 from `VirtualNetwork`; allow outbound TCP/443 to `Internet` |
| Public IP | Static Standard IP `cbpoc-pip-linux`, attached to the Linux VM |
| Linux VM and NIC | `cbpoc-linux`, `Standard_B1s`, Ubuntu 22.04 LTS Gen2, 30 GiB Standard_LRS OS disk |
| Windows VM and NIC | `cbpoc-win`, `Standard_B2s`, Windows Server 2022 Azure Edition, 128 GiB Standard_LRS OS disk |
| Storage account | Standard, LRS, TLS 1.2 minimum, private nested items; its name is derived from the prefix and subscription ID |

The storage module creates only the account by default; optional private blob
containers can be configured with `storage_containers`. The Windows VM has no
public IP. The Linux VM's public IP is protected by the NSG; the default
`admin_source_cidr` is `127.0.0.1/32`, so replace it with your trusted public
IP/CIDR in `terraform.tfvars` if you need SSH access. Do not use `0.0.0.0/0`
for SSH.

Against the currently recorded state, the validated plan adds six Terraform
resources (the two VMs and NICs, the public IP, and the storage account), updates
the existing NSG in place to add the SSH rule, and destroys nothing. The
resource group, VNet, subnet, NSG, and subnet association are retained and
moved to their module addresses.

Both VMs, the public IP, and storage incur Azure charges. VM availability,
quota, and the subscription's policies can also affect deployment. The
Windows administrator password is sensitive but is still stored in Terraform
state; protect and back up the state securely.

## Configure and deploy

1. Copy `terraform.tfvars.example` to `terraform.tfvars` in the repository
   root. Set `subscription_id` and the path to an existing SSH public key.
   The example's loopback-only `admin_source_cidr` is safe but won't allow
   remote SSH; replace it with your trusted public IP/CIDR if needed. If you
   don't already have a key, create one in PowerShell:

   ```powershell
   New-Item -ItemType Directory -Force "$HOME\.ssh" | Out-Null
   ssh-keygen -t ed25519 -f "$HOME\.ssh\azure-infra" -C "azure-infra"
   ```

   Then set `ssh_public_key_path = "~/.ssh/azure-infra.pub"`. If the generated
   storage account name is already taken, set a globally unique
   `storage_account_name` (3-24 lowercase letters or digits).
2. Set up the Terraform service principal once with
   `.\setup-terraform-sp-auth.ps1`. It must have permission to manage these
   resources, including permission to create the resource group at the
   subscription scope.
3. Run these commands from the repository root:

   ```powershell
   .\terraform-test.ps1 init
   .\terraform-test.ps1 plan
   .\terraform-test.ps1 apply
   ```

   The wrapper prompts securely for a Windows VM administrator password when
   `TF_VAR_windows_admin_password` is not already set. The password must be at
   least 12 characters and include at least three character types. It is not
   saved by the wrapper. You can also set that environment variable yourself
   for non-interactive use.

The local backend stores state in the repository-root `terraform.tfstate`.
The original state was migrated there from the old environment folder, and
its existing network resource addresses were moved into their module
addresses without recreating them. The environment-specific Terraform
configuration has been removed.

The wrapper authenticates Terraform as a dedicated service principal, not
your personal Azure CLI user. It decrypts the secret stored with Windows
DPAPI for the duration of a Terraform command and clears the process
environment afterward. The credentials are user- and machine-specific. For
initial setup or credential rotation, enter the service principal's
application/client ID, directory/tenant ID, and client secret when prompted
by `.\setup-terraform-sp-auth.ps1`. The tenant ID is not the subscription ID.

The Terraform provider is configured not to use Azure CLI authentication.
`.\login-spn.ps1` remains available for a separate interactive Azure CLI
login. The `IAC_PRINCIPAL_IDS` setting used by the drift-monitoring app expects
the service principal's object ID; Terraform authentication uses its
application/client ID.
