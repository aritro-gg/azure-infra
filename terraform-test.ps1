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
$linuxPasswordPointer = [IntPtr]::Zero
$windowsPasswordPointer = [IntPtr]::Zero
$clientSecret = $null
$linuxSecurePassword = $null
$windowsSecurePassword = $null
$names = @(
    "ARM_CLIENT_ID",
    "ARM_CLIENT_SECRET",
    "ARM_TENANT_ID",
    "ARM_USE_CLI",
    "TF_VAR_linux_admin_password",
    "TF_VAR_windows_admin_password"
)
$previousValues = @{}
$terraformExitCode = 1
$previousLocation = Get-Location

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

    Set-Location $PSScriptRoot

    $terraformArguments = @($args)
    if ($args[0] -in @("plan", "apply")) {
        if ([string]::IsNullOrWhiteSpace($env:TF_VAR_linux_admin_password)) {
            $linuxSecurePassword = Read-Host "Linux VM administrator password" -AsSecureString
            if ($linuxSecurePassword.Length -eq 0) {
                throw "The Linux VM administrator password cannot be empty."
            }

            $linuxPasswordPointer = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($linuxSecurePassword)
            $env:TF_VAR_linux_admin_password = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($linuxPasswordPointer)
        }

        if ([string]::IsNullOrWhiteSpace($env:TF_VAR_windows_admin_password)) {
            $windowsSecurePassword = Read-Host "Windows VM administrator password" -AsSecureString
            if ($windowsSecurePassword.Length -eq 0) {
                throw "The Windows VM administrator password cannot be empty."
            }

            $windowsPasswordPointer = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($windowsSecurePassword)
            $env:TF_VAR_windows_admin_password = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($windowsPasswordPointer)
        }

    }

    & terraform @terraformArguments
    $terraformExitCode = $LASTEXITCODE
}
finally {
    Set-Location $previousLocation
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
    if ($linuxPasswordPointer -ne [IntPtr]::Zero) {
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($linuxPasswordPointer)
    }
    if ($windowsPasswordPointer -ne [IntPtr]::Zero) {
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($windowsPasswordPointer)
    }
    $clientSecret = $null
    $secureSecret.Dispose()
    if ($null -ne $linuxSecurePassword) {
        $linuxSecurePassword.Dispose()
    }
    if ($null -ne $windowsSecurePassword) {
        $windowsSecurePassword.Dispose()
    }
}

exit $terraformExitCode
