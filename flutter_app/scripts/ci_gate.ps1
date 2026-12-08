# Local CI gate — mirrors .github/workflows/ci.yml quality job + optional builds.
# Exit non-zero blocks release candidate approval.
param(
  [switch]$SkipBuilds,
  [switch]$WithControlledFailure
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root
$repo = Split-Path -Parent $root
$reportDir = Join-Path $root "docs\ci"
New-Item -ItemType Directory -Force -Path $reportDir | Out-Null
$stamp = Get-Date -Format "yyyyMMdd-HHmmss"
$log = Join-Path $reportDir "gate-$stamp.log"

function Log($msg) {
  $line = "[{0}] {1}" -f (Get-Date -Format o), $msg
  Write-Host $line
  Add-Content -Path $log -Value $line
}

Log "CI gate start (SkipBuilds=$SkipBuilds ControlledFailure=$WithControlledFailure)"

Set-Location $repo
& powershell -ExecutionPolicy Bypass -File (Join-Path $root "scripts\secret_scan.ps1")
if ($LASTEXITCODE -ne 0) { throw "secret scan failed (exit $LASTEXITCODE)" }

Set-Location $root
Log "flutter pub get"
flutter pub get
if ($LASTEXITCODE -ne 0) { throw "pub get failed" }

Log "dart format gate"
dart format --output=none --set-exit-if-changed lib test integration_test
if ($LASTEXITCODE -ne 0) { throw "format gate failed — run: dart format lib test integration_test" }

Log "flutter analyze"
flutter analyze lib test integration_test
if ($LASTEXITCODE -ne 0) { throw "analyze failed" }

$failProbe = Join-Path $root "test\release\phase24_controlled_failure_test.dart"
if ($WithControlledFailure) {
  Log "INJECT controlled failure probe"
  @"
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Phase 24 controlled failure probe (must not ship)', () {
    expect(true, isFalse, reason: 'intentional CI gate failure');
  });
}
"@ | Set-Content -Path $failProbe -Encoding utf8
}

try {
  Log "flutter test"
  flutter test --reporter compact
  if ($LASTEXITCODE -ne 0) {
    if ($WithControlledFailure) {
      Log "CONTROLLED_FAILURE_CONFIRMED — release approval BLOCKED"
      throw "controlled failure blocked gate (expected)"
    }
    throw "tests failed"
  }
  if ($WithControlledFailure) {
    throw "controlled failure did not fail the suite — gate misconfigured"
  }
}
finally {
  if (Test-Path $failProbe) {
    Remove-Item -Force $failProbe
    Log "removed controlled failure probe"
  }
}

if (-not $SkipBuilds) {
  Log "flutter build apk --release"
  flutter build apk --release
  if ($LASTEXITCODE -ne 0) { throw "android apk build failed" }
  New-Item -ItemType Directory -Force -Path dist | Out-Null
  Copy-Item -Force "build\app\outputs\flutter-apk\app-release.apk" "dist\SPLATIK-android-ci-local.apk"

  Log "flutter build windows --release"
  flutter build windows --release
  if ($LASTEXITCODE -ne 0) { throw "windows build failed" }
  $zip = "dist\SPLATIK-windows-ci-local.zip"
  if (Test-Path $zip) { Remove-Item $zip }
  Compress-Archive -Path "build\windows\x64\runner\Release\*" -DestinationPath $zip -Force
}

Log "CI_GATE_PASS"
Write-Host "CI_GATE_PASS"
Write-Host "Report: $log"
