# Fail if likely signing secrets appear in tracked source (Phase 24).
$ErrorActionPreference = "Continue"
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
Set-Location $root

Write-Host "== secret scan (tracked files) =="
$forbidden = @(
  "flutter_app/android/key.properties",
  "flutter_app/android/local.properties"
)
foreach ($p in $forbidden) {
  git ls-files --error-unmatch $p 1>$null 2>$null
  if ($LASTEXITCODE -eq 0) {
    Write-Host "FAIL: tracked secret path: $p"
    exit 1
  }
}

# Literal password assignments only (ignore Gradle property reads).
$hits = git grep -nI -E "(storePassword|keyPassword)\s*=\s*[^$\s{].+" -- `
  ":!flutter_app/android/key.properties.example" `
  ":!flutter_app/docs/**" `
  ":!.github/**" `
  ":!flutter_app/android/app/build.gradle.kts" `
  ":!flutter_app/scripts/**" 2>$null
# Filter out YOUR_ placeholders and property map reads if any remain
$real = @()
if ($hits) {
  foreach ($line in ($hits -split "`n")) {
    if ($line -match 'YOUR_|keystoreProperties\[|secrets\.|getenv|Environment') { continue }
    if ($line.Trim().Length -gt 0) { $real += $line }
  }
}
if ($real.Count -gt 0) {
  Write-Host "FAIL: possible secret material in tracked files:"
  $real | ForEach-Object { Write-Host $_ }
  exit 1
}

$ks = git ls-files "*.jks" "*.keystore" 2>$null
if ($ks) {
  Write-Host "FAIL: keystore binary tracked by git"
  Write-Host $ks
  exit 1
}

Write-Host "PASS: no tracked signing credentials detected"
exit 0
