# Phase 21 — Professional Android & Windows Release Packaging

**Version:** `1.0.0+21`  
**Date:** 2026-12-08  
**Feature freeze:** still in effect ([FEATURE_FREEZE.md](FEATURE_FREEZE.md))

## Android identity

| Field | Value |
|-------|-------|
| Application name | **SPLATIK** (`android:label`) |
| Package / applicationId | `com.splatik.splatik` |
| Version name / code | `1.0.0` / `21` |
| Icon | `@mipmap/ic_launcher` (from `assets/branding/app_icon.png`) |
| Splash | `LaunchTheme` + `launch_background` (ink + centered icon) |
| Orientation | `sensorLandscape` |
| Immersive | `MainActivity` sticky immersive + Dart `reapplyImmersiveDisplay` |
| Assets | All gameplay images/fonts under `assets/` — bundled in APK/AAB |
| Signing | Release keystore via `android/key.properties` (gitignored) |

Artifacts: `dist/SPLATIK-android-1.0.0.apk`, `dist/SPLATIK-android-1.0.0.aab`

## Windows identity

| Field | Value |
|-------|-------|
| Executable | `splatik.exe` |
| Icon | `windows/runner/resources/app_icon.ico` |
| Install directory | `%ProgramFiles%\SPLATIK` (default) |
| Shortcuts | Start Menu (always); Desktop (optional task) |
| Uninstall | Add/Remove Programs via Inno Setup |
| Runtime payload | exe + Flutter/plugin DLLs + `data/` (AOT + assets) |
| Portable ZIP | Full Release folder (no installer) |

Artifacts:
- `dist/SPLATIK-windows-x64-1.0.0.zip`
- `dist/SPLATIK-windows-x64-setup-1.0.0.exe` (Inno Setup)

**Prerequisite:** Visual C++ 2015–2022 x64 redistributable on target PCs that do not already have it.

## Original desktop web interface

The Vite/React web project under repo `src/` is **preserved and not modified** by Phase 21. Native installers ship the Flutter desktop client only (desktop UX parity with the web game UI), not a WebView wrapper.

## Packaging commands

```powershell
cd flutter_app
.\scripts\package_professional.ps1
.\scripts\validate_release_packages.ps1
```

## Validation matrix

| Check | Status |
|-------|--------|
| Host analyze + automated tests | **PASS** (135/135) |
| Signed APK / AAB / ZIP / Setup.exe produced | **PASS** |
| Structural package validation (assets/DLLs/no debug markers) | **PASS** (`validate_release_packages.ps1`) |
| `apksigner verify` | **PASS** (local release cert) |
| Fresh Windows silent install → launch (no Flutter on PATH) → uninstall | **PASS** |
| Fresh install on Android without Flutter SDK | **NOT RUN** (no physical device attached) |
| LAN multiplayer on clean devices | **NOT RUN** |
| Offline play after install | Assets local in APK/ZIP; Android device confirmation **NOT RUN** |

Production certification (Phase 19) remains **NOT READY**. Packaging readiness for sideload/distribution builds is tracked here separately.
