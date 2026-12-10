$ErrorActionPreference = "Stop"

if ($args.Count -eq 0) {
    throw "Pass a Terraform command, for example: .\terraform-test.ps1 plan"
}

Get-Command terraform -ErrorAction Stop | Out-Null

$authDirectory = Join-Path $env:LOCALAPPDATA "azure-infra\terraform-test"
$configPath = Join-Path $authDirectory "config.json"
$secretPath = Join-Path $authDirectory "secret.dpapi"
if (-not (Test-Path $configPath) -or -not (Test-Path $secretPath)) {
    throw "Terraform service-principal credentials are not set up. Run .\setup-terraform-sp-auth.ps1 first."
}

$config = Get-Content -Path $configPath -Raw | ConvertFrom-Json
$encryptedSecret = (Get-Content -Path $secretPath -Raw).Trim()
$secureSecret = ConvertTo-SecureString -String $encryptedSecret
$secretPointer = [IntPtr]::Zero
$clientSecret = $null
$names = @("ARM_CLIENT_ID", "ARM_CLIENT_SECRET", "ARM_TENANT_ID", "ARM_USE_CLI")
$previousValues = @{}
$terraformExitCode = 1

try {
    $secretPointer = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secureSecret)
    $clientSecret = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($secretPointer)

    foreach ($name in $names) {
        $previousValues[$name] = [Environment]::GetEnvironmentVariable($name, "Process")
    }

    $env:ARM_CLIENT_ID = $config.client_id
    $env:ARM_CLIENT_SECRET = $clientSecret
    $env:ARM_TENANT_ID = $config.tenant_id
    $env:ARM_USE_CLI = "false"

    $terraformArguments = @("-chdir=environments\test") + $args
    & terraform @terraformArguments
    $terraformExitCode = $LASTEXITCODE
}
finally {
    foreach ($name in $names) {
        if ($null -eq $previousValues[$name]) {
            Remove-Item "Env:$name" -ErrorAction SilentlyContinue
        }
        else {
            [Environment]::SetEnvironmentVariable($name, $previousValues[$name], "Process")
        }
    }
    if ($secretPointer -ne [IntPtr]::Zero) {
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($secretPointer)
    }
    $clientSecret = $null
    $secureSecret.Dispose()
}

exit $terraformExitCode
