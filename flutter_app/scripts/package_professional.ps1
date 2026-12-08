# Phase 21 — Professional Android + Windows release packaging
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

$ver = "1.0.0"
$iscc = @(
  "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe",
  "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe",
  "$env:ProgramFiles\Inno Setup 6\ISCC.exe"
) | Where-Object { Test-Path $_ } | Select-Object -First 1

if (-not $iscc) {
  throw "Inno Setup 6 (ISCC.exe) not found. Install JRSoftware.InnoSetup via winget."
}

New-Item -ItemType Directory -Force -Path dist | Out-Null

Write-Host "== flutter analyze =="
flutter analyze lib test
if ($LASTEXITCODE -ne 0) { throw "analyze failed" }

Write-Host "== flutter test =="
flutter test
if ($LASTEXITCODE -ne 0) { throw "tests failed" }

Write-Host "== Android release APK (signed) =="
flutter build apk --release
if ($LASTEXITCODE -ne 0) { throw "apk build failed" }
Copy-Item -Force "build\app\outputs\flutter-apk\app-release.apk" "dist\SPLATIK-android-$ver.apk"
Copy-Item -Force "dist\SPLATIK-android-$ver.apk" "dist\SPLATIK-android-release.apk"

Write-Host "== Android App Bundle =="
flutter build appbundle --release
if ($LASTEXITCODE -ne 0) { throw "aab build failed" }
Copy-Item -Force "build\app\outputs\bundle\release\app-release.aab" "dist\SPLATIK-android-$ver.aab"
Copy-Item -Force "dist\SPLATIK-android-$ver.aab" "dist\SPLATIK-android-release.aab"

Write-Host "== Windows release =="
flutter build windows --release
if ($LASTEXITCODE -ne 0) { throw "windows build failed" }

$winSrc = "build\windows\x64\runner\Release"
$winZip = "dist\SPLATIK-windows-x64-$ver.zip"
if (Test-Path $winZip) { Remove-Item $winZip }
Compress-Archive -Path (Join-Path $winSrc "*") -DestinationPath $winZip -Force
Copy-Item -Force $winZip "dist\SPLATIK-windows-x64.zip"

Write-Host "== Windows Inno Setup installer =="
$iss = Join-Path $root "installer\windows\splatik.iss"
& $iscc $iss
if ($LASTEXITCODE -ne 0) { throw "Inno Setup compile failed" }

Write-Host "== Verify APK signing =="
$apk = "dist\SPLATIK-android-$ver.apk"
$apksigner = Get-ChildItem -Path "$env:LOCALAPPDATA\Android\Sdk\build-tools" -Recurse -Filter apksigner.bat -ErrorAction SilentlyContinue |
  Sort-Object FullName -Descending | Select-Object -First 1
if ($apksigner) {
  & $apksigner.FullName verify --verbose $apk
  if ($LASTEXITCODE -ne 0) { throw "apksigner verify failed" }
} else {
  Write-Host "WARN: apksigner not found — skipped signature verify"
}

Write-Host "Professional artifacts:"
Get-ChildItem dist\*$ver* | Format-Table Name, Length, LastWriteTime
Write-Host "PACKAGE_PROFESSIONAL_DONE"
