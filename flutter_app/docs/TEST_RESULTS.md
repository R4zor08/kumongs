# Automated test results — Phase 21 packaging

**Host:** Windows development machine (agent)  
**Date:** 2026-12-08  
**Flutter:** 3.47.8 / Dart 3.13.7  
**Candidate:** `1.0.0+21`

| Command | Result |
|---------|--------|
| `flutter analyze lib test` | **PASS** — 0 issues |
| `flutter test` | **PASS** — **135/135** |
| `validate_release_packages.ps1` | **PASS** |
| `apksigner verify` | **PASS** |
| Windows Setup silent install / launch / uninstall | **PASS** |
| Android device install (no Flutter SDK) | **NOT RUN** |

## Artifacts

| Artifact | Approx size |
|----------|------------:|
| `dist/SPLATIK-android-1.0.0.apk` | 82.6 MB |
| `dist/SPLATIK-android-1.0.0.aab` | 81 MB |
| `dist/SPLATIK-windows-x64-1.0.0.zip` | 41.8 MB |
| `dist/SPLATIK-windows-x64-setup-1.0.0.exe` | 40.1 MB |
