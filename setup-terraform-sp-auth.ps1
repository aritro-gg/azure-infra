$ErrorActionPreference = "Stop"

$clientId = Read-Host "Service principal application (client) ID"
$tenantId = Read-Host "Azure tenant ID"
$clientGuid = [Guid]::Empty
$tenantGuid = [Guid]::Empty
if (-not [Guid]::TryParse($clientId, [ref]$clientGuid)) {
    throw "The client ID must be a GUID."
}
if (-not [Guid]::TryParse($tenantId, [ref]$tenantGuid)) {
    throw "The tenant ID must be a GUID."
}

$secureSecret = Read-Host "Service principal client secret" -AsSecureString
if ($secureSecret.Length -eq 0) {
    $secureSecret.Dispose()
    throw "The client secret cannot be empty."
}

$authDirectory = Join-Path $env:LOCALAPPDATA "azure-infra\terraform-test"
$configPath = Join-Path $authDirectory "config.json"
$secretPath = Join-Path $authDirectory "secret.dpapi"

try {
    New-Item -ItemType Directory -Path $authDirectory -Force | Out-Null
    $config = @{
        client_id = $clientId
        tenant_id = $tenantId
    } | ConvertTo-Json
    Set-Content -Path $configPath -Value $config -Encoding UTF8
    $encryptedSecret = ConvertFrom-SecureString -SecureString $secureSecret
    Set-Content -Path $secretPath -Value $encryptedSecret -Encoding ASCII -NoNewline
    Write-Host "Terraform service-principal credentials saved for this Windows user."
}
finally {
    $secureSecret.Dispose()
}
