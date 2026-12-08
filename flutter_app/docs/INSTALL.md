# SPLATIK — Installation & release packaging

## Android

### Signing

1. Copy `android/key.properties.example` → `android/key.properties`.
2. Create a keystore (example):

```bash
keytool -genkeypair -v -keystore android/keystore/upload-keystore.jks -storetype JKS ^
  -keyalg RSA -keysize 2048 -validity 10000 -alias splatik
```

3. Fill `storePassword`, `keyPassword`, `keyAlias`, `storeFile` in `key.properties`.
4. **Never commit** `key.properties` or `*.jks`.

A local release keystore may already exist for sideload/dev packaging; Play Store distribution requires **your** upload key.

### Build APK / App Bundle

```bash
cd flutter_app
flutter build apk --release
flutter build appbundle --release
```

- APK: `build/app/outputs/flutter-apk/app-release.apk`
- AAB: `build/app/outputs/bundle/release/app-release.aab`

Install APK:

```bash
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

### Permissions

LAN multiplayer needs Wi‑Fi / multicast permissions (already in the manifest). Grant local network access when prompted. Deep links use `splatik://join`.

### Landscape & cutouts

The activity is locked to landscape (`sensorLandscape`). Immersive system UI is handled in `MainActivity` and re-applied on resume (`reapplyImmersiveDisplay`). Match HUD / touch controls pad with `MediaQuery.viewPadding` so notches do not cover chrome; the arena draws edge-to-edge.

**minSdk:** API **24** (Android 7.0). See [PHASE17_DEVICE_COMPAT.md](PHASE17_DEVICE_COMPAT.md) for the device matrix.

---

## Windows

### Build

```bash
cd flutter_app
flutter build windows --release
```

Output folder:

`build/windows/x64/runner/Release/`

Contains `splatik.exe`, Flutter/engine DLLs, plugin DLLs, and `data/` (assets + AOT).

### ZIP package (portable)

```powershell
.\scripts\package_release.ps1
```

Creates `dist/SPLATIK-windows-x64.zip` with the full Release folder contents (exe, DLLs, `data/` assets).

### Professional installer (recommended)

Requires [Inno Setup 6](https://jrsoftware.org/isinfo.php) (`ISCC.exe`).

```powershell
.\scripts\package_professional.ps1
```

Produces `dist/SPLATIK-windows-x64-setup-1.0.0.exe` with:
- Default install dir `%ProgramFiles%\SPLATIK`
- Start Menu shortcuts (app + uninstall)
- Optional desktop shortcut
- Add/Remove Programs uninstall entry

Silent install / uninstall examples:

```powershell
.\dist\SPLATIK-windows-x64-setup-1.0.0.exe /VERYSILENT /NORESTART
# Uninstall (path may vary):
& "${env:ProgramFiles}\SPLATIK\unins000.exe" /VERYSILENT
```

**Runtime prerequisite:** Visual C++ 2015–2022 x64 redistributable.

The original web desktop UI source under repo `src/` is preserved separately and is not embedded in the native installer.

### Firewall (LAN)

Allow UDP/TCP **28765–28766** for `splatik.exe`. See [LAN.md](LAN.md).

### First launch

- Default window **1280×720**, minimum **960×540**
- Title bar: **SPLATIK**
- Fullscreen: **F11** in-match, or Settings → Graphics → **Toggle fullscreen** (`window_manager.setFullScreen`). Maximize is not the same as exclusive fullscreen.
- Alt+Tab / minimize: held keys and mouse spray clear; LAN keeps syncing while backgrounded briefly.

---

## Configuration (in-app)

| Setting | Where |
|---------|--------|
| Nickname, favorite character | Settings |
| Graphics Auto / High / Balanced / Battery | Settings → Graphics |
| Master / music / SFX / mute | Settings → Audio |
| Joystick / button size, opacity, left-handed | Settings → Controls |
| Reduced motion, high contrast, shape markers | Settings → Accessibility |

Settings persist via `SharedPreferences`.

---

## Release builds (v1.0.0 / build 21)

```powershell
cd flutter_app
.\scripts\package_professional.ps1   # APK + AAB + ZIP + Windows setup.exe
.\scripts\validate_release_packages.ps1
```

Produces:
- `dist/SPLATIK-android-1.0.0.apk` / `.aab`
- `dist/SPLATIK-windows-x64-1.0.0.zip`
- `dist/SPLATIK-windows-x64-setup-1.0.0.exe`

Details: [PHASE21_PACKAGING.md](PHASE21_PACKAGING.md).  
**Feature freeze:** [FEATURE_FREEZE.md](FEATURE_FREEZE.md).  
**Certification status:** **NOT READY** — see [CERTIFICATION.md](CERTIFICATION.md).

Signing: [SECURITY.md](SECURITY.md) — never commit `key.properties` or keystore files.  
Testers: use [BETA_FEEDBACK_TEMPLATE.md](BETA_FEEDBACK_TEMPLATE.md) and Settings → Accessibility → **Copy diagnostics**.

---

## Fresh install / restart checklist

1. Install APK or unzip Windows package on a clean machine.
2. Launch → main menu shows **SPLATIK** logo and PLAY.
3. Quick start a solo match → engine loads map/sprites.
4. Force-quit and relaunch → settings nickname persists.
5. (Optional) Host LAN room → second device joins via code/QR/IP.
