# Azure Infrastructure (Terraform)

Modular Terraform repository for core Azure infrastructure, deployed via Azure DevOps using a Service Principal (SPN) service connection.

## Repository layout

```text
azure-infra/
├── modules/
│   ├── network/                # Composes resource-group, vnet, nsg, subnet, public-ip
│   ├── compute/                # Composes linux-vm, windows-vm
│   ├── storage-account/        # Storage account and private containers
│   ├── resource-group/         # Reusable leaf modules
│   ├── vnet/
│   ├── nsg/
│   ├── subnet/
│   ├── public-ip/
│   ├── linux-vm/
│   └── windows-vm/
├── pipeline/
│   └── azure-pipelines.yml     # Single-job SPN-based Azure DevOps pipeline
├── locals.tf
├── main.tf                     # Composes network, compute, and storage modules
├── outputs.tf
├── terraform.tfvars.example
├── variables.tf
├── versions.tf                 # Provider and azurerm remote backend config
├── .gitignore
├── .terraform.lock.hcl
└── README.md
```

Naming uses `${var.workload}-${var.environment}` (defaults: `core-shared`), tags use `workload`, `environment`, `owner`, `cost_center`, and `managed_by = "terraform"`, and all modules under `modules/` are generic and reusable.

## Azure DevOps setup (SPN-based)

1. **Service Connection:** In **Project settings → Service connections**, create an Azure Resource Manager connection named `azure-spn-connection` (Workload Identity Federation recommended, or manual Service Principal).
   - Grant **Contributor** on the target subscription.
   - If you set `backendUseAzureAdAuth` to `'true'`, also grant **Storage Blob Data Contributor** on the state storage account.
2. **Remote state backend:** Create a dedicated Azure Storage account and private `tfstate` container with blob versioning enabled.
3. **Pipeline variables (one-time):** In **Pipelines → your pipeline → Edit → Variables**, add:
   - `backend_resource_group_name` *(overrides YAML default `tfstate-rg`)*
   - `backend_storage_account_name` *(required — globally unique state storage account name)*
   - `linux_admin_password` *(secret — min 12 chars, 3+ character types)*
   - `windows_admin_password` *(secret — min 12 chars, 3+ character types)*
4. **Pipeline creation:** In **Pipelines → New pipeline**, choose **Azure Repos Git → `azure-infra` → Existing Azure Pipelines YAML file → `/pipeline/azure-pipelines.yml`**.

## Pipeline flow

On every run, the pipeline:
1. Installs Terraform `1.15.7` (SHA256-verified).
2. Authenticates via `AzureCLI@2` (`addSpnToEnvironment: true`, `use_cli = false`) — supports both OIDC and client secret SPNs.
3. Runs `terraform fmt -check -recursive`, `terraform init` (remote state key `core-shared/terraform.tfstate`), `terraform validate`, and `terraform plan`.
4. Applies automatically on `main` (skipped on PRs) when `runApply` is `true`, then cleans up `tfplan`.
