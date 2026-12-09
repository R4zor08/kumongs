# SPLATIK — Release Notes

## 1.0.0 (build 27) — Four-tier bots + local audio

**Feature freeze:** gameplay modes/characters/maps unchanged; bot tiers and audio enhanced per product request.  
**Details:** [ENHANCEMENT_DIFFICULTY_AUDIO.md](ENHANCEMENT_DIFFICULTY_AUDIO.md)  
**Certification:** **NOT READY** (device FPS/LAN still open).

- Easy / Normal / Hard / Insane bot skills (web + Flutter synced)
- Offline WAV music/SFX with working volume controls

---

## 1.0.0 (build 26) — Post-release maintenance + E2E audit

**Feature freeze:** yes — [FEATURE_FREEZE.md](FEATURE_FREEZE.md)  
**Maintenance:** [PHASE26_MAINTENANCE.md](PHASE26_MAINTENANCE.md) · [CHANGELOG.md](CHANGELOG.md)  
**E2E validation:** [FINAL_VALIDATION.md](FINAL_VALIDATION.md)  
**Certification status: NOT READY** (unchanged — [CERTIFICATION.md](CERTIFICATION.md)).

Establishes triage, validation gates, experimental isolation, and rollback archives for the stable v1.0.0 line. End-to-end audit re-ran analyze/tests/integration and rebuilt signed APK / AAB / Windows ZIP / Setup. **No gameplay or visual changes.**

### Operator tools

- `scripts/maintenance_gate.ps1` — required before stable publish  
- `scripts/archive_release.ps1` — snapshot `dist/` into `releases/archive/<ver>+<build>/`

---

## 1.0.0 (build 25) — Official release certification attempt (Phase 25)

**Feature freeze:** yes — [FEATURE_FREEZE.md](FEATURE_FREEZE.md)  
**Official package record:** [OFFICIAL_RELEASE_v1.0.0.md](OFFICIAL_RELEASE_v1.0.0.md)  
**Certification status: NOT READY** (see [CERTIFICATION.md](CERTIFICATION.md)).

Phase 25 packages the feature-frozen Flutter/Flame Android + Windows candidate and consolidates deliverables. It does **not** clear Phase 19/22 blockers. Do not ship as certified READY.

### Candidate artifacts

- `SPLATIK-android-1.0.0.apk` / `.aab`  
- `SPLATIK-windows-x64-setup-1.0.0.exe`  
- `SPLATIK-windows-x64-1.0.0.zip`  
- Source backup under `backups/`

### Known limitations

See [KNOWN_LIMITATIONS.md](KNOWN_LIMITATIONS.md).

---

## 1.0.0 (build 21) — Professional packaging

**Feature freeze:** yes — [FEATURE_FREEZE.md](FEATURE_FREEZE.md)  
**Packaging:** [PHASE21_PACKAGING.md](PHASE21_PACKAGING.md)  
**Certification status: NOT READY** (see [CERTIFICATION.md](CERTIFICATION.md)).

Phase 21 adds a Windows Inno Setup installer (`SPLATIK-windows-x64-setup-1.0.0.exe`) with Start Menu / optional Desktop shortcuts and uninstall, plus refreshed signed Android APK/AAB. Build number **21**; feature set unchanged from freeze.

### Installer artifacts

- Android: `SPLATIK-android-1.0.0.apk` / `.aab`  
- Windows: portable ZIP + `SPLATIK-windows-x64-setup-1.0.0.exe`

---

## 1.0.0 (build 20) — Feature freeze

**Feature freeze:** yes — [FEATURE_FREEZE.md](FEATURE_FREEZE.md)  
**Certification status: NOT READY** (see [CERTIFICATION.md](CERTIFICATION.md)).

Phase 20 freezes the v1.0.0 feature set after cleanup (orphan barrels removed, audio stub log spam silenced, signing docs hardened). Packaging builds are for the frozen codebase; store certification blockers from Phase 19 remain open.

### Included

- Full solo/Cup gameplay: 4 characters, 10 maps, 4 modes, 3 bot difficulties  
- Twin-stick touch + keyboard/mouse; landscape Android immersive; Windows window + F11 fullscreen  
- Offline LAN host/join (code / QR / IP)  
- Graphics Auto/High/Balanced/Battery; accessibility; privacy-safe diagnostics  
- Installable APK / AAB / Windows x64 ZIP via `scripts/package_release.ps1`

### Cleanup (no gameplay change)

- Removed unused `screens.dart` / `render.dart` barrels  
- Removed legacy `package_beta.ps1`  
- Audio stub methods no longer spam debug logs  
- Signing credential handling documented in [SECURITY.md](SECURITY.md)

### Known limitations

- **Audio:** Match SFX/music remain stubs  
- **Device / human validation:** Phase 19 blockers still open  

---

## 1.0.0-rc.19 (build 19) — Release Candidate

**Certification status: NOT READY** (see [CERTIFICATION.md](CERTIFICATION.md)).

This RC packaged the Flutter/Flame Android + Windows port for evaluation. It was **not** a production-certified store release.

### Included

- Full solo/Cup gameplay: 4 characters, 10 maps, 4 modes, 3 bot difficulties  
- Twin-stick touch + keyboard/mouse; landscape Android immersive; Windows window + F11 fullscreen  
- Offline LAN host/join (code / QR / IP) with reliability fixes from Phase 14  
- Graphics Auto/High/Balanced/Battery; accessibility settings; privacy-safe diagnostics export  
- Installable APK / AAB / Windows x64 ZIP (see `dist/` after packaging)

### Known limitations

- **Audio:** Match SFX/music are stubs (web WebAudio synth not ported; `flame_audio` toolchain block). Mute/volume still apply.  
- **Device validation:** Physical FPS soaks, interrupt matrix, and 4P LAN on hardware not completed in certification evidence.  
- **Beta:** No closed human beta with participant feedback on file.  
- **Assets:** Confirm redistribution rights before public store listing ([ASSETS_LICENSE.md](ASSETS_LICENSE.md)).

### Debug / development surfaces

- `/design` (design gallery) and `/system` (system status) are **omitted from release builds** (`kReleaseMode`).

### Upgrade from 1.0.0-beta.18

- Build number 19; channel `rc`  
- Same settings persistence keys; no intentional save wipe  

---

## Prior milestones

| Version | Note |
|---------|------|
| 1.0.0-beta.18 | Phase 18 beta packaging + diagnostics |
| 1.0.0+10 | Early migration packaging baseline |
