# Legacy RC packaging — superseded by package_release.ps1 for v1.0.0.
# Kept as a thin wrapper so older docs still work.
$ErrorActionPreference = "Stop"
Write-Host "NOTE: RC packaging superseded. Invoking package_release.ps1 for v1.0.0..."
& "$PSScriptRoot\package_release.ps1"
