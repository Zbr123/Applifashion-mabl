# Triggers the Applifashion regression plan locally, exactly like CI does.
# Usage:
#   .\scripts\run-mabl.ps1
#   .\scripts\run-mabl.ps1 -Upload

param(
    [string]$PlanId = 'bOsOfvuQ6YMFwgLasCRKVg-p',
    [switch]$Upload,
    [string]$ApkPath = 'Application\apks\main-app-inst.apk'
)

$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent $PSScriptRoot
$keyFile  = Join-Path $repoRoot 'Application\.secrets\mabl.key'
$mablCli  = 'C:\Users\sales\AppData\Roaming\npm\node_modules\@mablhq\mabl-cli\cli.js'

$appId = 'tE1gdYWzqkH4LvzOV37XKA-a'
$envId = 'EHj6BFOcWoN2AajScoKeHA-e'

if (-not (Test-Path $keyFile)) { throw "Missing key file: $keyFile" }
$key = (Get-Content $keyFile -Raw).Trim()
if ([string]::IsNullOrWhiteSpace($key)) { throw "Key file is empty: $keyFile" }

# Validate the key and persist it: `mobile-build-files upload` has no --api-key flag,
# only `deployments create` does. Same path as check-key.ps1 and the CI workflow.
& node $mablCli auth activate-key $key | Out-Null
if ($LASTEXITCODE -ne 0) { throw "mabl auth activate-key failed - the key was rejected." }

$extra = @()

if ($Upload) {
    $apkFull = Join-Path $repoRoot $ApkPath
    if (-not (Test-Path $apkFull)) { throw "APK not found: $apkFull" }

    Write-Host "Uploading $ApkPath ..." -ForegroundColor Cyan
    $out = & node $mablCli mobile-build-files upload $apkFull --platform android --version ("local-" + (Get-Date -Format 'yyyyMMdd-HHmm')) --labels ci
    $out | Write-Host

    $fileId = ($out | Select-String -Pattern '[A-Za-z0-9]{22}-a' -AllMatches).Matches.Value | Select-Object -First 1
    if (-not $fileId) { throw "Could not parse build file id from the upload output." }
    Write-Host "Build file id: $fileId" -ForegroundColor Green
    $extra += @('--android-app-file-id', $fileId)
}

$rev = (git -C $repoRoot rev-parse --short HEAD 2>$null)
if ($rev) { $extra += @('--revision', $rev.Trim()) }

Write-Host "Running plan $PlanId ..." -ForegroundColor Cyan
& node $mablCli deployments create `
    --application-id $appId `
    --environment-id $envId `
    --plan-ids $PlanId `
    --await-completion `
    --fast-failure `
    --api-key $key `
    @extra

if ($LASTEXITCODE -ne 0) {
    Write-Host "`nRun FAILED." -ForegroundColor Red
    exit $LASTEXITCODE
}
Write-Host "`nRun passed." -ForegroundColor Green
