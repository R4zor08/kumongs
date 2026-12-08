# Phase 26 — Maintenance validation gate for stable updates.
# Wraps CI quality/builds and asserts freeze + maintenance docs stay present.
# Exit non-zero blocks merge/publish of a stable update.
param(
  [switch]$SkipBuilds
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

Write-Host "== Phase 26 maintenance identity =="
$buildInfo = Get-Content (Join-Path $root "lib\core\build_info.dart") -Raw
if ($buildInfo -notmatch "kAppChannel = 'release'") {
  throw "Stable maintenance gate requires kAppChannel = 'release'"
}
if ($buildInfo -notmatch "kAppVersionName = '1\.0\.") {
  throw "Stable line must remain 1.0.x until an intentional major bump"
}

$requiredDocs = @(
  "docs\PHASE26_MAINTENANCE.md",
  "docs\BUG_TRIAGE.md",
  "docs\EXPERIMENTAL.md",
  "docs\ROLLBACK.md",
  "docs\MAINTENANCE_VALIDATION.md",
  "docs\CHANGELOG.md",
  "docs\FEATURE_FREEZE.md",
  "docs\PERFORMANCE_BENCHMARK.md"
)
foreach ($d in $requiredDocs) {
  $p = Join-Path $root $d
  if (-not (Test-Path $p)) { throw "Missing required doc: $d" }
}

$requiredScripts = @(
  "scripts\ci_gate.ps1",
  "scripts\archive_release.ps1",
  "scripts\package_professional.ps1"
)
foreach ($s in $requiredScripts) {
  $p = Join-Path $root $s
  if (-not (Test-Path $p)) { throw "Missing required script: $s" }
}

Write-Host "== Delegate to ci_gate.ps1 (SkipBuilds=$SkipBuilds) =="
$ciArgs = @("-ExecutionPolicy", "Bypass", "-File", (Join-Path $root "scripts\ci_gate.ps1"))
if ($SkipBuilds) { $ciArgs += "-SkipBuilds" }
& powershell @ciArgs
if ($LASTEXITCODE -ne 0) { throw "ci_gate failed (exit $LASTEXITCODE)" }

Write-Host "MAINTENANCE_GATE_PASS"
Write-Host "Remember: archive packages with archive_release.ps1 before overwriting dist/ stable names."
