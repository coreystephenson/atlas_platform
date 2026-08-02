[CmdletBinding()]
param(
    [string]$EnvironmentFile = "",
    [switch]$RemoveVolumes
)

$ErrorActionPreference = "Stop"

$scriptDirectory = Split-Path -Parent $MyInvocation.MyCommand.Path
$repositoryRoot = Resolve-Path (Join-Path $scriptDirectory "..\..")
$composeFile = Join-Path $repositoryRoot "deployment\docker-compose\control-center.yml"

if ([string]::IsNullOrWhiteSpace($EnvironmentFile)) {
    $EnvironmentFile = Join-Path $repositoryRoot "deployment\docker-compose\.env"
}

$args = @(
    "compose",
    "--env-file", $EnvironmentFile,
    "-f", $composeFile,
    "down"
)

if ($RemoveVolumes) {
    $args += "--volumes"
}

& docker @args
