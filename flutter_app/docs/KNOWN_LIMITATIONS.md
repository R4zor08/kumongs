# SPLATIK v1.0.0 — Known Limitations

**Build:** `1.0.0+26` (maintenance baseline)  
**Status:** Production certification **NOT READY** (see [CERTIFICATION.md](CERTIFICATION.md) / Phase 25). Maintenance process: [PHASE26_MAINTENANCE.md](PHASE26_MAINTENANCE.md).

| Limitation | Impact | Mitigation / status |
|------------|--------|---------------------|
| Match SFX / music are stubs | No WebAudio synth parity | Mute/volume gates work; `flame_audio` blocked on toolchain |
| Physical Android acceptance incomplete | No signed APK soak on phone tiers | Phase 22 **FAIL** — device matrix **NOT RUN** |
| Physical 4P / cross-platform LAN incomplete | LAN not proven on hardware | Protocol/unit sim **PASS**; device **NOT RUN** |
| Device FPS / wall-clock memory soaks missing | 60 FPS not certified on hardware | Host sim harnesses **PASS** only |
| Visual golden / screenshot matrix absent | Store visual parity not proven | Manual Windows menu smoke only |
| Human closed beta not obtained | Critical UX defects may be unknown | Phase 18 template only |
| Asset redistribution rights | Public store listing risk | Confirm before Play/retail ([ASSETS_LICENSE.md](ASSETS_LICENSE.md)) |
| Local upload keystore | Not a Play App Signing key | Rotate before store upload ([SECURITY.md](SECURITY.md)) |
| VC++ redistributable (Windows) | Fresh PCs may need runtime | Documented in INSTALL |

These are **release blockers** for an official READY declaration, not optional polish.
