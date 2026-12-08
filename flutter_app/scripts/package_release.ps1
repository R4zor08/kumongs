# Package SPLATIK v1.0.0 Android APK + AAB + Windows ZIP into dist/
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

$ver = "1.0.0"
New-Item -ItemType Directory -Force -Path dist | Out-Null

Write-Host "== flutter analyze =="
flutter analyze lib test
if ($LASTEXITCODE -ne 0) { throw "analyze failed" }

Write-Host "== flutter test =="
flutter test
if ($LASTEXITCODE -ne 0) { throw "tests failed" }

Write-Host "== Android release APK =="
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

Write-Host "v1.0.0 artifacts (feature freeze — see docs/FEATURE_FREEZE.md):"
Get-ChildItem dist\*$ver* | Format-Table Name, Length, LastWriteTime
