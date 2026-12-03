# Verifies the mabl API key works, without printing the key.
# Usage:  .\scripts\check-key.ps1
# Key file: Application\.secrets\mabl.key

$ErrorActionPreference = 'Stop'

$repoRoot  = Split-Path -Parent $PSScriptRoot
$keyFile   = Join-Path $repoRoot 'Application\.secrets\mabl.key'
$mablCli   = 'C:\Users\sales\AppData\Roaming\npm\node_modules\@mablhq\mabl-cli\cli.js'

if (-not (Test-Path $keyFile)) {
    Write-Host "Missing key file: $keyFile" -ForegroundColor Red
    Write-Host "Create it with your mabl API key (Settings > APIs), one line, no quotes."
    exit 1
}

$key = (Get-Content $keyFile -Raw).Trim()
if ([string]::IsNullOrWhiteSpace($key)) {
    Write-Host "Key file is empty." -ForegroundColor Red
    exit 1
}
Write-Host ("Key loaded: " + $key.Length + " chars, starts with '" + $key.Substring(0, 4) + "...'")

# Activate for this user profile so later CLI calls don't need the flag.
& node $mablCli auth activate-key $key | Out-Null

Write-Host "`nAuthenticated. Workspace contents:" -ForegroundColor Green
& node $mablCli applications list
