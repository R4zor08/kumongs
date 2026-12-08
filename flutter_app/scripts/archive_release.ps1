# Phase 26 — Snapshot current dist packages into rollback archive.
param(
  [string]$Version = "",
  [string]$Build = ""
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

$pubspec = Get-Content (Join-Path $root "pubspec.yaml") -Raw
if (-not $Version -or -not $Build) {
  if ($pubspec -match "version:\s*([0-9.]+)\+(\d+)") {
    if (-not $Version) { $Version = $Matches[1] }
    if (-not $Build) { $Build = $Matches[2] }
  } else {
    throw "Could not parse version from pubspec.yaml"
  }
}

$id = "$Version+$Build"
$dist = Join-Path $root "dist"
$dest = Join-Path $root "releases\archive\$id"
New-Item -ItemType Directory -Force -Path $dest | Out-Null

$files = @(
  "SPLATIK-android-$Version.apk",
  "SPLATIK-android-$Version.aab",
  "SPLATIK-windows-x64-$Version.zip",
  "SPLATIK-windows-x64-setup-$Version.exe"
)

$copied = @()
foreach ($name in $files) {
  $src = Join-Path $dist $name
  if (Test-Path $src) {
    Copy-Item -Force $src (Join-Path $dest $name)
    $copied += $name
  } else {
    Write-Warning "Missing artifact (skip): $name"
  }
}

if ($copied.Count -eq 0) {
  throw "No release artifacts found in dist/. Run package_professional.ps1 first."
}

$manifest = @"
SPLATIK release archive
id=$id
created=$(Get-Date -Format o)
host=$env:COMPUTERNAME
artifacts:
$(($copied | ForEach-Object { "  - $_" }) -join "`n")

Rollback: see docs/ROLLBACK.md
Do not mutate files in this folder; create a new id for new builds.
"@
Set-Content -Path (Join-Path $dest "MANIFEST.txt") -Value $manifest -Encoding utf8

Write-Host "ARCHIVE_DONE -> $dest"
$copied | ForEach-Object { Write-Host "  $_" }
