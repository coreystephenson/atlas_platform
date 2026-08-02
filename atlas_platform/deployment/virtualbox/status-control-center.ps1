[CmdletBinding()]
param(
    [string]$EnvironmentFile = ""
)

$ErrorActionPreference = "Stop"

$scriptDirectory = Split-Path -Parent $MyInvocation.MyCommand.Path
$repositoryRoot = Resolve-Path (Join-Path $scriptDirectory "..\..")
$composeFile = Join-Path $repositoryRoot "deployment\docker-compose\control-center.yml"

if ([string]::IsNullOrWhiteSpace($EnvironmentFile)) {
    $EnvironmentFile = Join-Path $repositoryRoot "deployment\docker-compose\.env"
}

docker compose `
    --env-file $EnvironmentFile `
    -f $composeFile `
    ps

Write-Host ""
Write-Host "Recent API logs:"
docker compose `
    --env-file $EnvironmentFile `
    -f $composeFile `
    logs --tail 50 api
