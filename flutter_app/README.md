# SPLATIK (Flutter / Flame)

Native **Android + Windows** port of the original React/TypeScript SPLATIK game.  
Source of truth for gameplay data remains the web project under `../src/` (unchanged).

**Version:** `1.0.0+27` (Easy/Normal/Hard/Insane bots + local audio — [docs/ENHANCEMENT_DIFFICULTY_AUDIO.md](docs/ENHANCEMENT_DIFFICULTY_AUDIO.md)).  
**Maintenance:** [docs/PHASE26_MAINTENANCE.md](docs/PHASE26_MAINTENANCE.md) · [docs/CHANGELOG.md](docs/CHANGELOG.md)  
**CI:** [docs/PHASE24_CI.md](docs/PHASE24_CI.md) · `.github/workflows/ci.yml`  
**Official package:** [docs/OFFICIAL_RELEASE_v1.0.0.md](docs/OFFICIAL_RELEASE_v1.0.0.md).  
**Production certification:** **NOT READY** — [docs/CERTIFICATION.md](docs/CERTIFICATION.md) · [docs/FINAL_VALIDATION.md](docs/FINAL_VALIDATION.md).

## Requirements

- Flutter **3.47+** / Dart **3.13+**
- Android Studio / SDK (for APK/AAB)
- Visual Studio with C++ desktop workload (for Windows)
- Windows 10+ and Android devices for on-device acceptance

## Run (debug)

```bash
cd flutter_app
flutter pub get
flutter run -d windows
flutter run -d <android-device-id>
```

## Test & analyze

```bash
flutter analyze lib test
flutter test
```

## Release packaging

See **[docs/INSTALL.md](docs/INSTALL.md)** for signed APK, Windows ZIP, signing, and LAN setup.  
Signing secrets: **[docs/SECURITY.md](docs/SECURITY.md)**.  
LAN: **[docs/LAN.md](docs/LAN.md)**.  
Parity: **[docs/FEATURE_PARITY.md](docs/FEATURE_PARITY.md)**.

```powershell
.\scripts\ci_gate.ps1 -SkipBuilds   # format + analyze + tests (release gate)
.\scripts\ci_gate.ps1               # + Android APK + Windows ZIP
.\scripts\package_professional.ps1  # APK + AAB + ZIP + Windows Setup.exe
.\scripts\validate_release_packages.ps1
.\scripts\backup_source.ps1         # source backup zip under ../backups/
```

Outputs land in `dist/` (gitignored).  
Docs: [FEATURE_FREEZE.md](docs/FEATURE_FREEZE.md) · [CERTIFICATION.md](docs/CERTIFICATION.md) · [RELEASE_NOTES.md](docs/RELEASE_NOTES.md).

## Known limitations

- Synthesized SFX/music from the web port are **stubbed** (`flame_audio` blocked on VS 2019 / C++20). Mute and volume settings still gate calls.
- Device FPS soaks and physical LAN matrix require real hardware (see migration status).
