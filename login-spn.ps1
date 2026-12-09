$ErrorActionPreference = "Stop"

Get-Command az -ErrorAction Stop | Out-Null

$clientId = Read-Host "Service principal application (client) ID"
$tenantId = Read-Host "Azure tenant ID"
$subscriptionId = Read-Host "Azure subscription ID"
$secureSecret = Read-Host "Service principal client secret" -AsSecureString
$secretPointer = [IntPtr]::Zero
$clientSecret = $null

Remove-Item Env:ARM_CLIENT_ID, Env:ARM_CLIENT_SECRET, Env:ARM_TENANT_ID, Env:ARM_SUBSCRIPTION_ID, Env:ARM_USE_CLI -ErrorAction SilentlyContinue

try {
    $secretPointer = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secureSecret)
    $clientSecret = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($secretPointer)

    az login --service-principal --username $clientId --password $clientSecret --tenant $tenantId --output none
    if ($LASTEXITCODE -ne 0) {
        throw "Azure CLI service-principal login failed (exit code $LASTEXITCODE)."
    }

    az account set --subscription $subscriptionId --output none
    if ($LASTEXITCODE -ne 0) {
        throw "Could not select the requested subscription (exit code $LASTEXITCODE)."
    }

    $accountJson = az account show --query '{subscriptionId:id,tenantId:tenantId,identity:user.name,identityType:user.type}' --output json
    if ($LASTEXITCODE -ne 0) {
        throw "Could not verify the active Azure CLI account (exit code $LASTEXITCODE)."
    }

    $account = $accountJson | ConvertFrom-Json
    if (-not [string]::Equals($account.identityType, "servicePrincipal", [StringComparison]::OrdinalIgnoreCase)) {
        throw "The active Azure CLI identity is not a service principal."
    }
    if (-not [string]::Equals($account.identity, $clientId, [StringComparison]::OrdinalIgnoreCase)) {
        throw "The active Azure CLI service principal does not match the client ID entered."
    }
    if (-not [string]::Equals($account.tenantId, $tenantId, [StringComparison]::OrdinalIgnoreCase)) {
        throw "The active Azure CLI tenant does not match the tenant ID entered."
    }
    if (-not [string]::Equals($account.subscriptionId, $subscriptionId, [StringComparison]::OrdinalIgnoreCase)) {
        throw "The active Azure CLI subscription does not match the subscription ID entered."
    }

    Write-Host "Azure CLI is logged in as the requested service principal for the selected subscription."
}
finally {
    if ($secretPointer -ne [IntPtr]::Zero) {
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($secretPointer)
    }
    $clientSecret = $null
    $secureSecret.Dispose()
}
