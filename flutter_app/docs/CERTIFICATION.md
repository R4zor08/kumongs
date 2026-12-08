# SPLATIK Phase 19 — Final Production Release Certification

**Candidate build:** `1.0.0-rc.19` (+19)  
**Channel:** `rc`  
**Certification date:** 2026-12-08  
**Flutter:** 3.47.8 / Dart 3.13.7 / Flame 1.38.2  

## Final release status

# **NOT READY**

Declared from actual validation evidence only. SPLATIK is **not** certified production-ready.

---

## Blocking gaps (mandatory for READY)

| ID | Requirement | Evidence | Status |
|----|-------------|----------|--------|
| B1 | Match SFX / music parity with web synth | AudioService stubs; `flame_audio` blocked (C++20 / toolchain) | **OPEN** |
| B2 | Human beta feedback / critical defect closure | Phase 18: participants **NOT OBTAINED** | **OPEN** |
| B3 | Physical Android low/mid/high + Windows iGPU/dGPU matrix | Phase 17 device matrix **NOT RUN** | **OPEN** |
| B4 | Physical cross-platform LAN (incl. 4P) soak | Unit/sim LAN **PASS**; device LAN **NOT RUN** | **OPEN** |
| B5 | Device 60 FPS / extended wall-clock soaks | Host CPU sim **PASS**; device DevTools **NOT RUN** | **OPEN** |
| B6 | Visual regression (web vs Win vs Android screenshots) | Protocol only; golden suite **absent** | **OPEN** |
| B7 | Store art redistribution rights confirmation | ASSETS_LICENSE.md ⚠️ | **OPEN** |

Any one of B1–B6 alone prevents a **READY** declaration under Phase 19 exit criteria.

---

## Executed validation (this certification attempt)

| Suite | Result |
|-------|--------|
| `flutter analyze lib test` | **PASS** — 0 issues |
| `flutter test` (full automated) | **PASS** — 129/129 |
| Phase 19 certification harness | **PASS** (blockers remain explicitly open) |
| Unlimited paint + KO heal (engine_parity) | **PASS** |
| Characters / maps / modes / cup / bots | **PASS** (Phase 18 scenarios + mode tests) |
| Terrain / collision unit tests | **PASS** |
| LAN protocol + reliability sim | **PASS** |
| Lifecycle / memory / rematch harnesses | **PASS** (Phases 15–17) |
| Release APK / AAB / Windows package | RC packaging to `dist/` |
| Design gallery / system status in release | Gated with `!kReleaseMode` — **PASS** |
| Installation on clean devices | **NOT RUN** |
| Visual golden / screenshot matrix | **NOT RUN** |
| Multiplayer on physical devices | **NOT RUN** |
| Critical perf on final device builds | **NOT RUN** |

---

## Requirement cross-check (summary)

| Release requirement | Automated / code | Device / human | Net |
|---------------------|------------------|----------------|-----|
| Visual + functional parity with web | Partial docs + tests | Screenshots **NOT RUN** | Incomplete |
| Characters, maps, modes, bots, anim, Cup | **PASS** unit | — | Soft-pass code |
| Audio | Stub only | — | **Fail parity** |
| Tournament (Cup) | **PASS** unit | Human Cup play **NOT RUN** | Soft-pass |
| Mobile landscape fullscreen | Code + native | Device **NOT RUN** | Soft-pass code |
| Windows desktop / FS / focus | Code + WindowListener | Device **NOT RUN** | Soft-pass code |
| Smooth gameplay / controls | Host perf harness | Device FPS **NOT RUN** | Incomplete |
| Map collisions / terrain | **PASS** unit | — | Soft-pass |
| Unlimited paint + KO heal | **PASS** unit | — | Soft-pass |
| Offline cross-platform LAN | Sim **PASS** | Physical **NOT RUN** | Incomplete |
| Stable memory / extended play | Accel soak **PASS** | Wall-clock **NOT RUN** | Incomplete |
| Platform lifecycle | Code + unit | Device interrupts **NOT RUN** | Soft-pass code |
| Settings + local assets | **PASS** | — | Soft-pass |
| Debug-only removed from release | Routes gated | — | Soft-pass |

---

## Path to READY

1. Unblock or replace audio (C++20 toolchain / alternate SFX) and re-verify mute/volume.  
2. Run Phase 17 device matrix + Phase 14 physical LAN; attach FPS/RSS logs.  
3. Enroll real beta testers; close Critical/High from feedback (Phase 18).  
4. Capture visual parity screenshot matrix (or goldens).  
5. Confirm asset redistribution rights for store.  
6. Re-run full automated suite + install smoke on final signed builds.  
7. Re-issue Phase 19 with status **READY** only when B1–B7 are closed or explicitly waived by product owner **in writing** (waivers are not assumed here).

## Related documents

- [FEATURE_PARITY.md](FEATURE_PARITY.md)  
- [PERFORMANCE.md](PERFORMANCE.md) / [PERFORMANCE_BENCHMARK.md](PERFORMANCE_BENCHMARK.md)  
- [PHASE17_DEVICE_COMPAT.md](PHASE17_DEVICE_COMPAT.md)  
- [PHASE18_BETA_REPORT.md](PHASE18_BETA_REPORT.md)  
- [RELEASE_NOTES.md](RELEASE_NOTES.md)  
- [INSTALL.md](INSTALL.md)  
- `../MIGRATION_STATUS.md`
