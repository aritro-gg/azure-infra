# Azure infrastructure (Terraform)

The repository root is the Terraform root module. Running [`pipeline/azure-pipelines.yml`](./pipeline/azure-pipelines.yml) in Azure DevOps validates, plans, and applies the modules wired in [`main.tf`](./main.tf) using a Service Principal (SPN) service connection.

## What gets deployed

With the defaults (`prefix = "cbpoc"`, `location = "centralindia"`), an apply manages these resources:

| Resource | Default name / configuration |
| --- | --- |
| Resource group | `cbpoc-rg` |
| Virtual network | `cbpoc-vnet`, `10.20.0.0/16` |
| Subnet | `cbpoc-subnet-app`, `10.20.1.0/24` |
| Network security group | `cbpoc-nsg-app`, associated with the subnet |
| NSG rules | Inbound SSH from `admin_source_cidr`; deny inbound TCP/443 from `VirtualNetwork`; allow outbound TCP/443 to `Internet` |
| Public IP | Static Standard IP `cbpoc-pip-linux`, attached to the Linux VM |
| Linux VM and NIC | `cbpoc-linux`, `Standard_B2as_v2`, Ubuntu 22.04 LTS Gen2, 30 GiB Standard_LRS OS disk |
| Windows VM and NIC | `cbpoc-win`, `Standard_B2as_v2`, Windows Server 2022 Azure Edition, 128 GiB Standard_LRS OS disk |
| Storage account | Standard, LRS, TLS 1.2 minimum, private nested items; name derived from prefix and subscription ID unless overridden |

The default `admin_source_cidr` is `127.0.0.1/32`. Replace it with your trusted public IP/CIDR when you need SSH access—do not use `0.0.0.0/0`.

Both VMs, the public IP, and storage incur Azure charges. VM administrator passwords are sensitive but are stored inside Terraform state; protect the state storage account with RBAC and versioning.

## Azure DevOps setup (SPN-based)

### 1. Create a Service Principal service connection
In Azure DevOps: **Project settings → Service connections → New service connection → Azure Resource Manager**.
- Choose **Workload identity federation** (recommended, no expiring client secret) or **Service principal (manual/automatic)** with a client secret.
- Name it `azure-spn-connection` (or update `azureServiceConnection` in `pipeline/azure-pipelines.yml`).
- Grant the SPN:
  - **Contributor** (or least-privilege equivalent) on the target subscription or resource group.
  - **Storage Blob Data Contributor** on the Terraform remote state storage account/container (required when `backendUseAzureAdAuth` is `'true'`).

The pipeline uses `AzureCLI@2` with `addSpnToEnvironment: true` and keeps `use_cli = false` in [`provider.tf`](./provider.tf). It automatically handles both OIDC tokens (Workload Identity Federation) and client secrets.

### 2. Create the remote state backend
[`backend.tf`](./backend.tf) uses the `azurerm` backend with configuration supplied at `terraform init` time. Create an Azure Storage account and private container (for example, `tfstate`), with blob versioning enabled.

If you already have a local `terraform.tfstate` from earlier runs, migrate it once before running the pipeline so Terraform does not try to recreate existing resources:

```powershell
$env:ARM_USE_CLI = "false"
# Set ARM_CLIENT_ID, ARM_CLIENT_SECRET, ARM_TENANT_ID, ARM_SUBSCRIPTION_ID for your SPN

terraform init -migrate-state `
  -backend-config="resource_group_name=<state-rg>" `
  -backend-config="storage_account_name=<state-storage-account>" `
  -backend-config="container_name=tfstate" `
  -backend-config="key=azure-infra/terraform.tfstate" `
  -backend-config="use_azuread_auth=true"
```

### 3. Add the 2 secret VM passwords (one-time)
The non-secret backend defaults (`cbpoc-tfstate-rg`, `cbpoctfstate7a9c0610`, `tfstate`, `azure-infra/terraform.tfstate`) are already set in `pipeline/azure-pipelines.yml`.

In Azure DevOps, open your pipeline → **Edit → Variables** and add these once (or put them in a **Pipelines → Library → Variable group** named `terraform-vars` and uncomment `- group: terraform-vars` in `pipeline/azure-pipelines.yml`):

| Variable | Secret | Notes |
| --- | --- | --- |
| `backend_resource_group_name` | No | Resource group hosting the Terraform state storage account |
| `backend_storage_account_name` | No | Storage account name for remote state |
| `backend_container_name` | No | Blob container name (e.g. `tfstate`) |
| `backend_key` | No | Blob path (e.g. `azure-infra/terraform.tfstate`) |
| `linux_admin_password` | **Yes** | Min 12 chars, 3+ character types |
| `windows_admin_password` | **Yes** | Min 12 chars, 3+ character types |
| `subscription_id` | No | Optional; defaults to the service connection's subscription |
| `admin_source_cidr` | No | Optional; defaults to `127.0.0.1/32` |
| `location` | No | Optional; defaults to `centralindia` |
| `prefix` | No | Optional; defaults to `cbpoc` |
| `storage_account_name` | No | Optional; leave unset to derive from prefix and subscription ID |

### 4. Create the Environment and Pipeline
1. In **Pipelines → Environments**, create an environment named `test` (matching `environmentName` in `pipeline/azure-pipelines.yml`). Add **Approvals and checks** if you want manual approval before `Apply`.
2. In **Pipelines → New pipeline**, choose **Azure Repos Git**, select `azure-infra`, choose **Existing Azure Pipelines YAML file**, and select `/pipeline/azure-pipelines.yml`.
3. Authorize the pipeline to access the `azure-spn-connection` service connection when prompted on the first run.

## Pipeline stages

1. **Validate** — checks formatting (`terraform fmt -check -recursive`), runs `terraform init -backend=false`, and runs `terraform validate`.
2. **Plan** — authenticates with the SPN service connection, initializes the remote `azurerm` backend, generates `tfplan`, and publishes it as a pipeline artifact.
3. **Apply** — runs only on `main` (skipped on PRs) when `runApply` is `true`, behind the `test` environment. Downloads and applies the exact `tfplan` from the `Plan` stage.

> **Security note:** Published `tfplan` artifacts can contain sensitive variable values (such as VM passwords). Restrict pipeline/artifact permissions and configure short artifact retention in Azure DevOps project settings.

## Local usage

To run Terraform locally with an SPN, export `ARM_CLIENT_ID`, `ARM_CLIENT_SECRET`, `ARM_TENANT_ID`, `ARM_SUBSCRIPTION_ID`, `ARM_USE_CLI=false`, `TF_VAR_linux_admin_password`, and `TF_VAR_windows_admin_password`, then run standard `terraform init` / `plan` / `apply` commands.
