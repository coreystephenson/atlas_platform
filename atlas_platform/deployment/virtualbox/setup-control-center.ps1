[CmdletBinding()]
param(
    [int]$HttpPort = 8088,
    [string]$EnvironmentFile = "",
    [switch]$RecreateSecrets
)

$ErrorActionPreference = "Stop"

function New-HexSecret {
    param([int]$Bytes = 32)
    $buffer = New-Object byte[] $Bytes
    [System.Security.Cryptography.RandomNumberGenerator]::Fill($buffer)
    return [Convert]::ToHexString($buffer).ToLowerInvariant()
}

function Get-LanIPv4 {
    $addresses = Get-NetIPAddress -AddressFamily IPv4 |
        Where-Object {
            $_.IPAddress -notlike "127.*" -and
            $_.IPAddress -notlike "169.254.*" -and
            $_.InterfaceAlias -notmatch "vEthernet|VirtualBox|Loopback"
        } |
        Sort-Object InterfaceMetric

    if ($addresses) {
        return $addresses[0].IPAddress
    }

    return "localhost"
}

$scriptDirectory = Split-Path -Parent $MyInvocation.MyCommand.Path
$repositoryRoot = Resolve-Path (Join-Path $scriptDirectory "..\..")
$composeFile = Join-Path $repositoryRoot "deployment\docker-compose\control-center.yml"

if ([string]::IsNullOrWhiteSpace($EnvironmentFile)) {
    $EnvironmentFile = Join-Path $repositoryRoot "deployment\docker-compose\.env"
}

if (!(Test-Path $composeFile)) {
    throw "Compose file not found: $composeFile"
}

if ($RecreateSecrets -or !(Test-Path $EnvironmentFile)) {
    Write-Host "Creating Atlas Control Center environment file..." -ForegroundColor Cyan

    $postgresPassword = New-HexSecret 32
    $adminKey = New-HexSecret 32

    @"
ATLAS_POSTGRES_PASSWORD=$postgresPassword
ATLAS_ADMIN_KEY=$adminKey
ATLAS_HTTP_PORT=$HttpPort
"@ | Set-Content -Path $EnvironmentFile -Encoding utf8NoBOM

    Write-Host "Environment created: $EnvironmentFile" -ForegroundColor Green
}
else {
    Write-Host "Using existing environment: $EnvironmentFile" -ForegroundColor Green
}

$envValues = @{}
Get-Content $EnvironmentFile | ForEach-Object {
    if ($_ -match '^\s*([^#=]+)=(.*)$') {
        $envValues[$matches[1].Trim()] = $matches[2].Trim()
    }
}

if (!$envValues.ContainsKey("ATLAS_ADMIN_KEY")) {
    throw "ATLAS_ADMIN_KEY is missing from $EnvironmentFile"
}

Write-Host "Building and starting Atlas Control Center..." -ForegroundColor Cyan

docker compose `
    --env-file $EnvironmentFile `
    -f $composeFile `
    up -d --build

if ($LASTEXITCODE -ne 0) {
    throw "Docker Compose failed."
}

$lanIp = Get-LanIPv4
$baseUrl = "http://${lanIp}:$HttpPort"
$localUrl = "http://localhost:$HttpPort"
$healthUrl = "$localUrl/health/live"

Write-Host "Waiting for the Control Center..." -ForegroundColor Cyan

$ready = $false
for ($attempt = 1; $attempt -le 60; $attempt++) {
    try {
        $response = Invoke-WebRequest -Uri $healthUrl -UseBasicParsing -TimeoutSec 3
        if ($response.StatusCode -eq 200) {
            $ready = $true
            break
        }
    }
    catch {
        Start-Sleep -Seconds 2
    }
}

if (!$ready) {
    Write-Host ""
    docker compose `
        --env-file $EnvironmentFile `
        -f $composeFile `
        ps

    throw "Control Center did not become healthy within two minutes."
}

Write-Host "Creating one-time VirtualBox agent registration token..." -ForegroundColor Cyan

$headers = @{
    "X-Atlas-Admin-Key" = $envValues["ATLAS_ADMIN_KEY"]
}

$body = @{
    expiresInMinutes = 120
    description = "first-virtualbox-deployment"
} | ConvertTo-Json

$tokenResponse = Invoke-RestMethod `
    -Method Post `
    -Uri "$localUrl/api/v1/admin/registration-tokens" `
    -Headers $headers `
    -ContentType "application/json" `
    -Body $body

$resultPath = Join-Path $scriptDirectory "first-vm-registration.txt"

@"
Atlas Platform First VM Registration
Generated: $(Get-Date -Format o)

Control Center URL:
$baseUrl

One-time registration token:
$($tokenResponse.token)

Token expires:
$($tokenResponse.expiresAt)

Dashboard:
$baseUrl
"@ | Set-Content -Path $resultPath -Encoding utf8NoBOM

Write-Host ""
Write-Host "============================================================" -ForegroundColor Green
Write-Host " Atlas Control Center is ready" -ForegroundColor Green
Write-Host "============================================================" -ForegroundColor Green
Write-Host ""
Write-Host "Dashboard:" -ForegroundColor Yellow
Write-Host "  $baseUrl"
Write-Host ""
Write-Host "Use these values in Ubuntu Bootstrap:" -ForegroundColor Yellow
Write-Host ""
Write-Host "Control Center URL:"
Write-Host "  $baseUrl"
Write-Host ""
Write-Host "One-time registration token:"
Write-Host "  $($tokenResponse.token)"
Write-Host ""
Write-Host "Saved to:"
Write-Host "  $resultPath"
Write-Host ""
Write-Host "The token expires at $($tokenResponse.expiresAt)."
