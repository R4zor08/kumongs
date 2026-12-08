# Structural validation of Phase 21 release packages (no Flutter SDK required to *run* the apps).
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root
$ver = "1.0.0"
$fail = 0

function Ok($msg) { Write-Host "[PASS] $msg" }
function Bad($msg) { Write-Host "[FAIL] $msg"; $script:fail++ }

$apk = "dist\SPLATIK-android-$ver.apk"
$aab = "dist\SPLATIK-android-$ver.aab"
$zip = "dist\SPLATIK-windows-x64-$ver.zip"
$setup = "dist\SPLATIK-windows-x64-setup-$ver.exe"

foreach ($f in @($apk, $aab, $zip, $setup)) {
  if (Test-Path $f) { Ok "exists $f ($([math]::Round((Get-Item $f).Length/1MB,1)) MB)" }
  else { Bad "missing $f" }
}

# Windows ZIP contents
if (Test-Path $zip) {
  $tmp = Join-Path $env:TEMP "splatik-zip-check"
  if (Test-Path $tmp) { Remove-Item -Recurse -Force $tmp }
  Expand-Archive -Path $zip -DestinationPath $tmp -Force
  if (Test-Path (Join-Path $tmp "splatik.exe")) { Ok "ZIP contains splatik.exe" } else { Bad "ZIP missing splatik.exe" }
  if (Test-Path (Join-Path $tmp "flutter_windows.dll")) { Ok "ZIP contains flutter_windows.dll" } else { Bad "ZIP missing flutter_windows.dll" }
  if (Test-Path (Join-Path $tmp "data\flutter_assets")) { Ok "ZIP contains flutter_assets" } else { Bad "ZIP missing data/flutter_assets" }
  $devMarkers = Get-ChildItem $tmp -Recurse -File -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -match '^(vm_service|dds|kernel_blob\.bin)$' -or $_.FullName -match '\\(test|integration_test)\\' }
  if ($devMarkers) { Bad "ZIP may contain dev resources: $($devMarkers.Name -join ', ')" }
  else { Ok "ZIP has no obvious Flutter debug/dev markers" }
  Remove-Item -Recurse -Force $tmp
}

# Android APK asset + package checks via aapt if available
$aapt = Get-ChildItem -Path "$env:LOCALAPPDATA\Android\Sdk\build-tools" -Recurse -Filter aapt.exe -ErrorAction SilentlyContinue |
  Sort-Object FullName -Descending | Select-Object -First 1
if ($aapt -and (Test-Path $apk)) {
  $badging = & $aapt.FullName dump badging $apk 2>&1 | Out-String
  if ($badging -match "name='com\.splatik\.splatik'") { Ok "APK applicationId com.splatik.splatik" } else { Bad "APK applicationId mismatch" }
  if ($badging -match "versionName='1\.0\.0'") { Ok "APK versionName 1.0.0" } else { Bad "APK versionName mismatch" }
  if ($badging -match "application-label:'SPLATIK'") { Ok "APK label SPLATIK" } else { Bad "APK label mismatch" }
  if ($badging -match "screenOrientation") { Ok "APK reports orientation metadata present" }
} else {
  Write-Host "[SKIP] aapt badging (SDK build-tools not found)"
}

# Confirm web src untouched marker
if (Test-Path "..\src\shared\splatik\data.ts") { Ok "Original web desktop source (src/) preserved outside Flutter package" }
else { Bad "Web src/ missing — unexpected" }

if ($fail -gt 0) {
  Write-Host "VALIDATION_FAILED ($fail)"
  exit 1
}
Write-Host "VALIDATION_OK"
