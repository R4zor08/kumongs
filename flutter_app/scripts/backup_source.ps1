# Backup complete SPLATIK source (no node_modules / build / secrets / dist binaries).
$ErrorActionPreference = "Stop"
$repo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$stamp = Get-Date -Format "yyyyMMdd-HHmmss"
$outDir = Join-Path $repo "backups"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
$zip = Join-Path $outDir "SPLATIK-1.0.0-source-$stamp.zip"

$stage = Join-Path $env:TEMP "splatik-src-backup-$stamp"
if (Test-Path $stage) { Remove-Item -Recurse -Force $stage }
New-Item -ItemType Directory -Force -Path $stage | Out-Null

$robolog = Join-Path $env:TEMP "splatik-backup-robo.log"
robocopy $repo $stage /E /NFL /NDL /NJH /NJS /nc /ns /np `
  /XD node_modules .git build .dart_tool dist backups `
  /XF key.properties *.jks *.keystore local.properties |
  Out-File $robolog
# robocopy exit codes 0-7 are success-ish
if ($LASTEXITCODE -ge 8) { throw "robocopy failed: $LASTEXITCODE" }

if (Test-Path $zip) { Remove-Item $zip }
Compress-Archive -Path (Join-Path $stage "*") -DestinationPath $zip -Force
Remove-Item -Recurse -Force $stage

Write-Host "Backup written: $zip"
Get-Item $zip | Format-Table Name, Length, LastWriteTime
