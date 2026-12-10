# SPLATIK Migration Status — React/TypeScript → Flutter/Flame

**Source of truth:** `src/` (unchanged)  
**Flutter app:** `flutter_app/`  
**Targets:** Android + Windows (shared Dart codebase)  
**Flutter:** 3.47.8 / Dart 3.13.7 / Flame 1.38.2

---

## Phase plan

| Phase | Name | Status |
|------:|------|--------|
| 1 | Source analysis & project initialization | **PASS WITH BLOCKERS** |
| 2 | Asset migration & design system | **PASS** |
| 3 | Complete UI, screen migration & navigation | **PASS** |
| 4 | Native Flame game engine | **PASS** |
| 5 | Characters, maps, animations, terrain & collision | **PASS** |
| 6 | Responsive mobile & Windows input | **PASS** |
| 7 | Game modes, bot AI, Cup, match progression | **PASS** |
| 8 | Native offline LAN multiplayer | **PASS WITH CAVEATS** |
| 9 | Performance, responsiveness & long-session stability | **PASS WITH CAVEATS** |
| 10 | Final QA, production readiness & release packaging | **PASS WITH CAVEATS** |
| 11 | Comprehensive post-development source audit | **PASS WITH CAVEATS** |
| 12 | Cross-platform visual & functional parity | **PASS WITH CAVEATS** |
| 13 | Advanced gameplay smoothness / frame pacing / input latency | **PASS WITH CAVEATS** |
| 14 | Advanced cross-platform LAN multiplayer reliability | **PASS WITH CAVEATS** |
| 15 | Long-session stability, memory leaks & resource mgmt | **PASS WITH CAVEATS** |
| 16 | Final UI/UX polishing & gameplay presentation | **PASS WITH CAVEATS** |
| 17 | Device compatibility & application lifecycle | **PASS WITH CAVEATS** |
| 18 | Real-world beta testing & defect resolution | **PASS WITH CAVEATS** |
| 19 | Final production release certification | **NOT READY** |
| 20 | Final codebase cleanup & feature freeze | **PASS** |
| 21 | Professional Android & Windows release packaging | **PASS WITH CAVEATS** |
| 22 | Physical device release acceptance testing | **FAIL** |
| 23 | Production fault tolerance & crash recovery | **PASS** |
| 24 | Automated testing & continuous integration | **PASS** |
| 25 | Official production release v1.0.0 | **NOT READY** |
| 26 | Post-release maintenance & continuous performance improvement | **PASS** |
| — | E2E audit Phases 1–26 (final validation) | **NOT READY** |
| — | Easy/Normal/Hard/Insane + local audio (build 27) | **PASS** (host); device audio **NOT RUN** |
| — | Staged UI/landscape/AI/audio/perf + dual builds (build 28) | **PASS** (host); device matrix **NOT RUN** |
| — | Screenshot UI parity pass (build 29) | **PASS** (host); device visual **NOT RUN** |

---

## Build 29 — Screenshot UI parity (short landscape)

### Status

**PASS** on host gates (`1.0.0+29`). Fixed short-landscape DesignScale floor, main-menu breakpoints/nav labels, character 3-col short roster, maps/setup two-pane on phones, settings short horizontal tabs + graphics AUTO card. Widget/nav tests **PASS**; Android APK rebuilt. Device screenshot compare vs attached web refs **NOT RUN**.

---

## Build 28 — Staged UI parity + dual release packages

### Status

**PASS** on host staged gates (`1.0.0+28`). UI parity fixes (lobby/setup/character/settings/menu), landscape immersive, AI four tiers, WAV audio completion, analyze/tests green, Android APK + Windows zip packaged. Physical device acceptance **NOT RUN** (`adb` empty). Production certification still **NOT READY**.

Evidence: [STAGE_VALIDATION_1.0.0+28.md](flutter_app/docs/STAGE_VALIDATION_1.0.0+28.md).

---

## Build 27 — Four-tier AI + local audio

### Status

**PASS** on host automated gates (`1.0.0+27`). Difficulty enum + skill curve updated on Flutter and web; bundled WAV audio via `audioplayers`. Physical device audio/FPS/LAN remain **NOT RUN**. Production certification still **NOT READY**.

Record: [ENHANCEMENT_DIFFICULTY_AUDIO.md](flutter_app/docs/ENHANCEMENT_DIFFICULTY_AUDIO.md).

---

## E2E Audit — Phases 1–26 Final Validation

### Release status

# **NOT READY**

Full requirement audit against source + automated gates + release rebuilds. Physical Android/LAN/FPS evidence still missing (`adb` empty). Open blockers **B1–B7** unchanged. Details: [FINAL_VALIDATION.md](flutter_app/docs/FINAL_VALIDATION.md).

### Validation snapshot

| Check | Result |
|-------|--------|
| `flutter analyze` | **PASS** |
| Automated tests | **PASS** (149/149) |
| Windows integration smoke | **PASS** |
| Signed APK / AAB / Windows ZIP / Setup | **PASS** (`1.0.0+26`) |
| Host perf vs benchmarks | **PASS** (no host regression) |
| Device FPS / LAN / clean install matrix | **NOT RUN** / Phase 22 **FAIL** |
| Audio parity | **FAIL** / **BLOCKED** (stubs) |
| Critical code fixes this audit | None required (no new repro criticals) |

Web `src/` was **not** modified. No new features added.

---

## Phase 26 — Post-Release Maintenance & Continuous Performance Improvement

### Status

# **PASS**

Maintenance program established for stable **v1.0.0** (`1.0.0+26`). No gameplay features added. Phase 19/25 certification remains **NOT READY**; Phase 22 remains **FAIL**.

### Deliverables

| Item | Path |
|------|------|
| Process | [PHASE26_MAINTENANCE.md](flutter_app/docs/PHASE26_MAINTENANCE.md) |
| Triage | [BUG_TRIAGE.md](flutter_app/docs/BUG_TRIAGE.md) |
| Changelog | [CHANGELOG.md](flutter_app/docs/CHANGELOG.md) |
| Experimental lane | [EXPERIMENTAL.md](flutter_app/docs/EXPERIMENTAL.md) |
| Rollback | [ROLLBACK.md](flutter_app/docs/ROLLBACK.md) + `scripts/archive_release.ps1` |
| Validation | [MAINTENANCE_VALIDATION.md](flutter_app/docs/MAINTENANCE_VALIDATION.md) + `scripts/maintenance_gate.ps1` |
| Catalog test | `test/release/phase26_maintenance_test.dart` |

### Validation

| Check | Result |
|-------|--------|
| Analyzer / automated tests | **PASS** — `maintenance_gate.ps1 -SkipBuilds` (format, analyze, **149** tests) |
| Android + Windows release builds | Required for publish (full gate without `-SkipBuilds`); not re-packaged this phase |
| Feature freeze preserved | Catalogs unchanged; channel `release`; build `1.0.0+26` |
| Perf non-regression | Host harnesses in suite **PASS**; device FPS still **NOT RUN** |
| Rollback archive | `releases/archive/1.0.0+25/` populated from Phase 25 dist |
| Critical defects introduced | **None** (process-only phase) |
| Dependency bumps | **Deferred** — newer pub versions noted; update only after compatibility testing |

Web `src/` was **not** modified.

---

## Phase 25 — Official Production Release v1.0.0

### Release status

# **NOT READY**

Evidence-only. Mandatory Phase 19 blockers (B1–B6) remain open; Phase 22 physical device acceptance remains **FAIL**. Candidate packages and docs are produced; SPLATIK is **not** declared production-ready.

### Deliverables

| Item | Path / note |
|------|-------------|
| Flutter source | `flutter_app/` |
| Signed APK | `flutter_app/dist/SPLATIK-android-1.0.0.apk` |
| AAB | `flutter_app/dist/SPLATIK-android-1.0.0.aab` |
| Windows Setup | `flutter_app/dist/SPLATIK-windows-x64-setup-1.0.0.exe` |
| Windows ZIP | `flutter_app/dist/SPLATIK-windows-x64-1.0.0.zip` |
| Assets | `flutter_app/assets/` |
| Install / gameplay / LAN / requirements | `docs/INSTALL.md`, `GAMEPLAY.md`, `LAN.md`, `SYSTEM_REQUIREMENTS.md` |
| Perf / device / limitations / notes | `PERFORMANCE_BENCHMARK.md`, `PHASE17_DEVICE_COMPAT.md`, `KNOWN_LIMITATIONS.md`, `RELEASE_NOTES.md` |
| Official package record | [OFFICIAL_RELEASE_v1.0.0.md](flutter_app/docs/OFFICIAL_RELEASE_v1.0.0.md) |
| Source backup | `backups/SPLATIK-1.0.0-source-*.zip` |
| Build | `1.0.0+25` |

### Final validation snapshot

| Check | Result |
|-------|--------|
| Phases 1–24 roll-up | See table; 19 **NOT READY**, 22 **FAIL** |
| Automated analyze/tests | **PASS** (Phase 25 run) |
| Critical unresolved defects | **Yes** (audio parity; device acceptance) |
| Official READY? | **No** |

Web `src/` was **not** modified. No new features added in Phase 25.

---

## Phase 24 — Automated Testing & Continuous Integration

### Status

# **PASS**

Version-controlled git + GitHub Actions CI + local `ci_gate.ps1`. Format/analyze/tests/builds are gated; release-gate fails if any upstream job fails. Signing credentials stay outside source (gitignore + secret scan + optional GitHub Secrets).

### Delivered

- `.github/workflows/ci.yml` (quality → android → windows → release-gate)
- `scripts/ci_gate.ps1`, `secret_scan.ps1` / `.sh`
- `integration_test/app_boot_smoke_test.dart`
- Catalog test + docs: [PHASE24_CI.md](flutter_app/docs/PHASE24_CI.md)
- Build: `1.0.0+23`

### Validation

| Check | Result |
|-------|--------|
| Controlled failure blocks gate | **PASS** (exit ≠ 0; intentional) |
| Restored pipeline passes | **PASS** (145 tests) |
| Integration smoke | **PASS** |
| Secret scan | **PASS** |
| Android/Windows CI artifacts | **PASS** `dist/SPLATIK-*-ci-local.*` |

Web `src/` was **not** modified. Phase 19 cert / Phase 22 device acceptance remain open.

---

## Phase 23 — Production Fault Tolerance & Crash Recovery

### Status

# **PASS**

Recoverable faults surface non-PII banners; corrupt settings are healed on disk; match load failures offer menu recovery; LAN leave preserves sticky reasons; unexpected errors no longer fail silently without diagnostics. Phase 22 device acceptance remains **FAIL**; production certification remains **NOT READY**.

### Delivered

- `ErrorWidget` + zone/`FlutterError` hooks → journal + optional `FaultBanner`
- Settings corrupt heal + sanitize clamps (`SettingsRepository`)
- Match boot/restart catch → `loadError` + gameplay recovery UI
- `RoomSession.lastDisconnectReason` + `leaveLanFully(reason:)`
- Input release on gameplay dispose; nickname removed from boot log
- Tests: `test/core/phase23_fault_test.dart`
- Docs: [PHASE23_FAULT_TOLERANCE.md](flutter_app/docs/PHASE23_FAULT_TOLERANCE.md)
- Build: `1.0.0+22`
- Validation: `flutter analyze` **PASS**; `flutter test` **PASS** (full suite)

Web `src/` was **not** modified.

---

## Phase 22 — Physical Device Release Acceptance Testing

### Status

# **FAIL**

Acceptance incomplete. Release is **not** ready. Android hardware and 4P LAN were unavailable; Windows interactive coverage was partial (menus verified; full mode/map/Cup/settings/LAN matrix not completed). Device FPS / input latency / wall-clock memory soaks were **not** measured.

### Devices

| Device | Specs | Build | Result |
|--------|-------|-------|--------|
| Acer Extensa 215-51G (Windows 10) | i5-10210U, 8 GB, UHD + MX230 | `1.0.0+21` ZIP | Partial menu smoke **PASS**; full matrix **FAIL** |
| Android | — | APK present | **NOT RUN** (`adb` empty) |

### Key evidence

- Offline soft-pass: local assets, no idle TCP from `splatik.exe`
- Process: Responding; WS ~45 MB steady; Peak WS ~412 MB
- Host `p13_all_maps` avg **0.096 ms** (no sim regression vs Phase 20)
- Report: [PHASE22_DEVICE_ACCEPTANCE.md](flutter_app/docs/PHASE22_DEVICE_ACCEPTANCE.md)

Web `src/` was **not** modified.

---

## Phase 21 — Professional Android & Windows Release Packaging

### Status

# **PASS WITH CAVEATS**

Professional sideload packages are produced and Windows install/uninstall smoke passed on the host. Physical Android clean-device install and LAN acceptance remain **NOT RUN** (no device attached). Phase 19 production certification remains **NOT READY**.

### Deliverables

| Artifact | Path |
|----------|------|
| Signed Android APK | `flutter_app/dist/SPLATIK-android-1.0.0.apk` (~82.6 MB) |
| Android App Bundle | `flutter_app/dist/SPLATIK-android-1.0.0.aab` (~81 MB) |
| Windows portable ZIP | `flutter_app/dist/SPLATIK-windows-x64-1.0.0.zip` (~41.8 MB) |
| Windows Setup (Inno) | `flutter_app/dist/SPLATIK-windows-x64-setup-1.0.0.exe` (~40.1 MB) |
| Inno script | `flutter_app/installer/windows/splatik.iss` |
| Packaging script | `flutter_app/scripts/package_professional.ps1` |
| Package validator | `flutter_app/scripts/validate_release_packages.ps1` |
| Packaging report | [PHASE21_PACKAGING.md](flutter_app/docs/PHASE21_PACKAGING.md) |

### Android configuration verified

- Name `SPLATIK`, id `com.splatik.splatik`, version `1.0.0+21`
- Icon + splash, `sensorLandscape`, immersive sticky
- Assets bundled locally; APK signed (local upload keystore)

### Windows installer verified

- Install dir, Start Menu + optional Desktop shortcuts, Add/Remove uninstall
- Payload includes exe, Flutter/plugin DLLs, `data/flutter_assets`
- Host silent install → launch (PATH without Flutter) → uninstall: **PASS**

### Validation

| Check | Result |
|-------|--------|
| `flutter analyze` / `flutter test` | **PASS** (135/135) |
| Package structural validation | **PASS** |
| `apksigner verify` | **PASS** (CN=SPLATIK Local Release) |
| Windows install/launch/uninstall smoke | **PASS** |
| Android install on device without Flutter | **NOT RUN** |
| LAN / full gameplay on clean devices | **NOT RUN** |
| Web `src/` preserved | **PASS** (untouched) |

Web `src/` was **not** modified.

---

## Phase 20 — Final Codebase Cleanup & Feature Freeze

### Status

# **PASS**

v1.0.0 feature set frozen (`1.0.0+20`, channel `release`). Cleanup was conservative: no engine/networking behavior changes, no new features. Phase 19 production certification remains **NOT READY**.

### Cleanup performed

| Action | Detail |
|--------|--------|
| Removed dead barrels | `lib/screens/screens.dart`, `lib/game/render/render.dart` |
| Removed legacy script | `scripts/package_beta.ps1` |
| Quieted debug spam | `AudioService` stub `appLog.d` calls removed (mute/volume gates kept) |
| Removed temp root logs | `p3_*.txt` |
| Signing hygiene | [SECURITY.md](flutter_app/docs/SECURITY.md); gitignore covers keystore + `key.properties` |
| Version freeze | `pubspec` + `build_info.dart` → `1.0.0+20` / `release` |
| Feature freeze doc | [FEATURE_FREEZE.md](flutter_app/docs/FEATURE_FREEZE.md) |
| Source backup | `backups/SPLATIK-1.0.0-source-20261208-164948.zip` (~105 MB; excludes secrets/build) |
| Git | Initialized; stable branch **`release/1.0.0`** (mirrored on `main`) |

### Intentionally not changed

- Engine / LAN / input / HUD logic (no architectural consolidation of `W`/`H` aliases)
- Live pubspec dependencies (all still used)
- Debug-only `/design` and `/system` routes (still gated by `!kReleaseMode`)
- Game assets and designs

### Validation

| Check | Result |
|-------|--------|
| `flutter analyze lib test` | **PASS** (0 issues) |
| `flutter test` | **PASS** (132/132) |
| Android + Windows release builds | Built as `1.0.0` artifacts |
| Feature parity catalog | Unchanged counts (4/10/4/3) |
| Perf vs pre-cleanup | Host `p13_all_maps` ~0.115 ms/step avg — no engine regression |

Web `src/` was **not** modified.

---

## Phase 19 — Final Production Release Certification

### Release status

# **NOT READY**

Evidence-only. Mandatory device/human/audio/visual validations remain unexecuted or incomplete. SPLATIK is **not** declared production-ready.

### Deliverables

| Deliverable | Status |
|-------------|--------|
| Signed Android release APK (RC) | **Built** `flutter_app/dist/SPLATIK-android-1.0.0-rc.19.apk` (~82.6 MB) |
| Android App Bundle | **Built** `flutter_app/dist/SPLATIK-android-1.0.0-rc.19.aab` (~81 MB) |
| Windows x64 ZIP package | **Built** `flutter_app/dist/SPLATIK-windows-x64-1.0.0-rc.19.zip` (~41.8 MB; no MSI — ZIP is the Windows deliverable) |
| Flutter source (`flutter_app/`) | Present |
| Local game assets | Present under `flutter_app/assets/` |
| Installation docs | [docs/INSTALL.md](flutter_app/docs/INSTALL.md) |
| Min / recommended requirements | [docs/SYSTEM_REQUIREMENTS.md](flutter_app/docs/SYSTEM_REQUIREMENTS.md) · [PHASE17_DEVICE_COMPAT.md](flutter_app/docs/PHASE17_DEVICE_COMPAT.md) |
| Performance benchmark report | [docs/PERFORMANCE_BENCHMARK.md](flutter_app/docs/PERFORMANCE_BENCHMARK.md) |
| Device compatibility report | [docs/PHASE17_DEVICE_COMPAT.md](flutter_app/docs/PHASE17_DEVICE_COMPAT.md) |
| Beta testing report | [docs/PHASE18_BETA_REPORT.md](flutter_app/docs/PHASE18_BETA_REPORT.md) |
| Feature parity report | [docs/FEATURE_PARITY.md](flutter_app/docs/FEATURE_PARITY.md) |
| Final release notes | [docs/RELEASE_NOTES.md](flutter_app/docs/RELEASE_NOTES.md) |
| Certification record | [docs/CERTIFICATION.md](flutter_app/docs/CERTIFICATION.md) |
| Packaging script | [scripts/package_rc.ps1](flutter_app/scripts/package_rc.ps1) |
| `MIGRATION_STATUS.md` | This file |

### Validation (executed vs mandatory)

| Check | Result |
|-------|--------|
| Phases 1–18 recorded | Complete with caveats (see table above) |
| `flutter analyze lib test` | **PASS** (0 issues) |
| `flutter test` | **PASS** (129/129) |
| Phase 19 cert harness | **PASS** (documents open blockers) |
| Debug routes gated in release | **PASS** (`!kReleaseMode`) |
| RC APK / AAB / Windows ZIP | **Built** (signed via local `key.properties`) |
| Audio parity | **FAIL** (stubs) |
| Human beta | **NOT OBTAINED** |
| Device matrix / physical LAN / device FPS / visual goldens / clean install | **NOT RUN** |

### Phase 19 verdict

# **NOT READY**

Do not ship as production-certified. Close blockers B1–B7 in [CERTIFICATION.md](flutter_app/docs/CERTIFICATION.md), then re-run Phase 19.

Web `src/` was **not** modified.

---

## Phase 18 — Real-World Beta Testing & Defect Resolution

### Delivered

- Versioned beta: `1.0.0-beta.18+18` + `scripts/package_beta.ps1`
- Privacy-safe `DiagnosticJournal` + Settings **Copy diagnostics**
- [docs/BETA_FEEDBACK_TEMPLATE.md](flutter_app/docs/BETA_FEEDBACK_TEMPLATE.md) (severity / repro / no unnecessary PII)
- Automated scenario regression: `test/release/phase18_beta_scenarios_test.dart`
- Report: [docs/PHASE18_BETA_REPORT.md](flutter_app/docs/PHASE18_BETA_REPORT.md)

### Validation (executed)

| Check | Result |
|-------|--------|
| `flutter analyze` | **PASS** (0 issues) |
| `flutter test` (full suite) | **PASS** (123/123) |
| Phase 18 beta scenario harness | **PASS** |
| Android beta APK | **Built** `dist/SPLATIK-android-1.0.0-beta.18.apk` (~83 MB) |
| Windows beta ZIP | **Built** `dist/SPLATIK-windows-x64-1.0.0-beta.18.zip` (~42 MB) |
| Human beta participants / feedback | **NOT OBTAINED** |
| 4P cross-platform LAN with people | **NOT RUN** |
| Critical/High code defects from automation | **None open** |

### Phase 18 verdict

**PASS WITH CAVEATS** — installable beta builds, diagnostics, and templates are ready; automated scenarios pass. **No fabricated player feedback.** Physical/human beta remains outstanding.

Web `src/` was **not** modified.

---

## Phase 17 — Device Compatibility & Application Lifecycle

### Delivered

- LAN-aware suspend (keep sim/net; `GuestSync.noteActivity` on resume)
- Android immersive re-apply on resume; edge-to-edge arena + viewPadding HUD/touch
- Windows `WindowListener` (blur/min/restore/resize/FS); F11 + Settings fullscreen
- Audio `pauseAll`/`resumeAll`; touch overlay remount after interrupts
- Memory pressure → graphics step-down; AutoGraphics `forceDown`
- Docs: `docs/PHASE17_DEVICE_COMPAT.md` (requirements + honest device matrix), INSTALL updates
- Harness: `test/core/phase17_lifecycle_test.dart`

### Validation (executed)

| Check | Result |
|-------|--------|
| `flutter analyze` | **PASS** |
| `flutter test` (full suite) | **PASS** (114/114) |
| Phase 17 lifecycle unit tests | **PASS** |
| Physical Android low/mid/high matrix | **NOT RUN** |
| Physical Windows iGPU/dGPU / scaling matrix | **NOT RUN** |
| Device interrupt / fresh-install / FPS logs | **NOT RUN** |

### Phase 17 verdict

**PASS WITH CAVEATS** — lifecycle and platform hooks are in place with automated coverage. Physical device matrix rows remain **NOT RUN**; min/recommended requirements are documented.

Web `src/` was **not** modified.

---

## Phase 16 — Final UI/UX Polishing & Gameplay Presentation

### Delivered

- Hearts / touch HUD spacing / announce motion+SFX / mode chip & fighter strip readability
- Menu fade-scale transitions; map postcard & knockdown entrance motion
- Audio lifecycle (music guard/stop, de-dupe, single win); optional haptics setting
- Anim `filterQuality` blend fix; soft-lerp renderScale; load veil; readable-text HUD
- Docs + harness: `docs/PHASE16_POLISH.md`, `test/ui/phase16_polish_test.dart`

### Validation (executed)

| Check | Result |
|-------|--------|
| `flutter analyze` | **PASS** (0 issues) |
| `flutter test` (full suite) | **PASS** (109/109) |
| Device side-by-side vs web / multi-landscape / device FX FPS | **NOT RUN** |

### Phase 16 verdict

**PASS WITH CAVEATS** — polish landed without redesign; automated regressions green. Physical Android/Windows visual matrix remains **NOT RUN**.

Web `src/` was **not** modified.

---

## Phase 15 — Long-Session Stability & Resource Management

### Delivered

- Guest LAN: `leaveLanFully` + `_stopGuestTransport` on drop (ping/TCP no longer leak)
- Host: `_lastGameSeq` pruned on peer drop / leave
- Rematch: recycle baked paint into pools; tear down LAN handlers before re-boot (no duplicate loops)
- `ArenaRenderer`: label cache LRU cap 64; paint splat compact after bake; pool free-list cap 512
- Memory pressure: `didHaveMemoryPressure` → terrain + label trim
- Lifecycle: suspend/resume catch-up reset (existing) verified in harness
- Docs + harness: `docs/PHASE15_STABILITY.md`, `test/game/phase15_stability_test.dart`

### Validation (executed)

| Check | Result |
|-------|--------|
| `flutter analyze` (lib + phase15 test) | **PASS** (0 issues) |
| `flutter test` (full suite) | **PASS** (105/105) |
| Phase 15 stability suite | **PASS** (8/8) |
| 100 rematch cycles | **PASS** — avg ~7 ms/cycle; peak fighters 4 |
| Map/character switching (48) | **PASS** |
| Accelerated ~30 min sim (108k @ 60 Hz) | **PASS** — wall ~5 s; step avg ~43 µs; 40 in-sim rematches; entity caps held |
| 2h-pattern block (extra 30 min sim) | **PASS** — wall ~6 s; entity caps held |
| Room host/join ×12 loopback | **PASS** |
| Suspend/resume catch-up clamp | **PASS** |
| Wall-clock 30 min / 2 h / 8 h / 24 h device soaks | **NOT RUN** |
| Device DevTools FPS/RSS during soaks | **NOT RUN** |

### Phase 15 verdict

**PASS WITH CAVEATS** — confirmed leak fixes and automated rematch/soak harnesses are green. Multi-hour wall-clock device soaks remain **NOT RUN** (environment limitation).

Web `src/` was **not** modified.

---

## Phase 14 — LAN Multiplayer Reliability

### Delivered

- Host sync / guest FX coalesce (`mergeSnapshotFx`); stale snaps still apply paint deltas
- TCP queue: snapshot/input latest-wins; reliable room messages preferred under backpressure
- Host prefers TCP **28766** (ephemeral fallback); code-only joins use discovery (no false port)
- Discovery stale-hit prune (5s); guest soft reconcile blends velocity; gradual clock pull
- Mid-match guest drop → `RemoteInputs.drop` + remote fighter becomes bot
- `LanNetSim` harness + `test/networking/lan_reliability_test.dart`
- Docs: `docs/LAN.md`, `docs/PHASE14_LAN.md`

### Validation (executed)

| Check | Result |
|-------|--------|
| `flutter analyze` | **PASS** (0 issues) |
| `flutter test` | **PASS** (97/97) |
| LAN reliability suite | **PASS** (11/11) — latency/loss matrix + FX merge + loopback 2P |
| Sim: 20 ms / 0% loss | 200/200 delivered |
| Sim: 50 ms / 1% | 196/4 |
| Sim: 100 ms / 3% | 193/7 |
| Sim: 200 ms / 5% + jitter | 191/9 |
| Lossy snap FX recovery | 59/60 delivered; 118 FX applied via merge |
| Physical Android↔Windows / hotspot / 4P extended | **CAVEAT** — not run in this environment |
| Device host/guest FPS under LAN | **CAVEAT** — pending DevTools on devices |

### Phase 14 verdict

**PASS WITH CAVEATS** — reliability fixes and simulated latency/loss tests are in place with recorded numbers. Cross-device matrix and extended 4P soaks remain manual device work.

Web `src/` was **not** modified.

---

## Phase 13 — Smoothness, Frame Pacing & Input Latency

### Delivered

- Profiled loop hotspots (HUD rebuilds, saveLayer, guest apply, unused alpha, input catch-up edges)
- `MatchHudNotifier` + visual equality — Flame `GameWidget` isolated from HUD ticks
- Fixed 60 Hz sim; display-rate leftover `alpha` extrapolates fighters/shots (90/120/144 Hz safe)
- Roll/lob edges once per hitch frame; held move/aim/fire every substep; cooldowns unchanged
- Guest: coalesce snapshots; fixed-timestep prediction
- Render: clipped paint tint layer, paint reuse, floater/hex caches; match asset preload
- Docs + harness: `docs/PERFORMANCE.md`, `test/game/perf_phase13_test.dart`
- Windows **profile** build produced (`Profile/splatik.exe`)

### Validation (executed)

| Check | Result |
|-------|--------|
| `flutter analyze` | **PASS** (0 issues) |
| `flutter test` | **PASS** (86/86) |
| Sim soak all maps × challenge (6000 steps) | **PASS** — aggregate p95 **0.096 ms** (CPU) |
| Input edge stress 18 000 frames (5 min @ 60 Hz sim) | **PASS** — ~8 µs/sample; no edge replay |
| 120 Hz wall → 60 sim steps / s | **PASS** |
| `flutter build windows --profile` | **PASS** + smoke launch |
| Physical Android / Windows DevTools FPS, 1% lows, p95 frame ms | **CAVEAT** — not measured here; template in PERFORMANCE.md |
| On-device 5‑min multitouch soak | **CAVEAT** — harness covers logic; device soak pending |

### Phase 13 verdict

**PASS WITH CAVEATS** — host-side pacing/input/render optimizations are implemented and measured (sim CPU + input harness + profile build). **Stable 60 FPS on devices is not claimed** until DevTools numbers are recorded on physical Android and Windows.

Web `src/` was **not** modified.

---

## Phase 12 — Cross-Platform Visual & Functional Parity

### Delivered

- Screen-by-screen comparison vs web `src/` frames; no redesign
- Gameplay HUD: **SPLAT!** go banner, map postcard, knockdown/spectate chrome
- Character select: HD animated `SpritePreview` (web LOOP)
- `TropicalBackground`: gradient tints + image blur where web uses CSS gradients/blur
- Logo respects reduced motion; results plays win SFX gate + winner gradient
- Windows keeps desktop/web control chrome; Android landscape + touch adaptations documented
- Docs: `flutter_app/docs/VISUAL_PARITY.md` (intentional platform diffs + screenshot protocol)

### Validation

| Check | Result |
|-------|--------|
| `flutter analyze` | **PASS** (0 issues) |
| `flutter test` | **PASS** (81/81) |
| Static 11 / 4 / 10 / 4 / 3 inventory | **PASS** |
| Gameplay rules (modes / bots / Cup) | **PASS** (shared engine + tests) |
| Pixel screenshot regression matrix | **CAVEAT** — protocol in `VISUAL_PARITY.md`; archive folder `docs/screenshots/phase12/` |
| Synthesized audio vs web | **CAVEAT** — stubs (unchanged) |

### Phase 12 verdict

**PASS WITH CAVEATS** — visual/functional identity matches the web reference aside from documented platform adaptations (touch controls, safe areas, audio stubs). Full multi-platform screenshot archives remain a manual capture step per `VISUAL_PARITY.md`.

Web `src/` was **not** modified.

---

## Phase 11 — Post-Development Source Code Audit

### Audit summary

Full `lib/` review (lifecycle, LAN races, pools, rebuilds, stubs). Evidence + fixes: `flutter_app/docs/PHASE11_AUDIT.md`.

### Fixes applied (no gameplay-rule changes)

- Guest LAN exit/rematch bridging (`lan_guest_bridge`, gameplay + results listeners)
- Join cancel/generation; mid-match hello reject-before-mutate; leaveRoom clears handlers/seq
- Guest projectile pool recycle; silence → `onLanLost`
- Settings applied via listener (not `build`); banner/floater TextPainter dispose; `renderScale` on camera zoom

### Validation

| Check | Result |
|-------|--------|
| `flutter analyze` | **PASS** (0 issues) |
| `flutter test` | **PASS** (80/80) |
| `flutter build windows --release` | **PASS** |
| `flutter build apk --release` | **PASS** |
| Critical LAN lifecycle defects A1–A2 | **FIXED** |
| Audio synthesis / deep-link cold start | **CAVEAT** — documented open items |
| Device acceptance soaks | **CAVEAT** — unchanged from Phases 8–10 |

### Phase 11 verdict

**PASS WITH CAVEATS** — no unresolved *confirmed critical* defects after fixes; remaining items are known blockers (audio toolchain, deep-link package, physical-device soaks), not unfixed crashes/leaks from the audit.

Web `src/` was **not** modified.

---

## Phase 10 — Final QA, Production Readiness & Release

### Delivered

- Version **1.0.0+10**; app title **SPLATIK** (Android / Windows / MaterialApp)
- Branding icon + ink splash; `flutter_launcher_icons` for Android mipmaps + Windows `.ico`
- Release signing via `android/key.properties` + local upload keystore (example + gitignore)
- Removed unused `flutter_svg`; deleted orphan foundation/deferred Phase banners; debug routes gated to non-release
- Release logging silenced for debug/info; audio unlock/startMusic wired on first menu input (stubs remain)
- Docs: `README.md`, `docs/INSTALL.md`, `docs/GAMEPLAY.md`, `docs/ASSETS_LICENSE.md`, `docs/TEST_RESULTS.md`, updated `FEATURE_PARITY.md`
- Package script `scripts/package_release.ps1`
- Artifacts in `flutter_app/dist/`: APK, AAB, Windows ZIP

### Validation

| Check | Result |
|-------|--------|
| `flutter analyze` | **PASS** (0 issues) |
| `flutter test` | **PASS** (76/76) |
| Static parity (11 screens / 4 chars / 10 maps / 4 modes / 3 diffs / 37 assets) | **PASS** |
| Signed Android release APK | **PASS** (~82 MB → `dist/SPLATIK-android-release.apk`) |
| Android App Bundle | **PASS** (~81 MB → `dist/SPLATIK-android-release.aab`) |
| Windows release + ZIP | **PASS** (~42 MB → `dist/SPLATIK-windows-x64.zip`) |
| Synthesized SFX/music parity with web | **CAVEAT** — stubs only (`flame_audio` blocked) |
| Physical Android + Windows install / LAN / FPS soaks | **CAVEAT** — not run on devices in this environment |
| Play Store upload-key / art-rights sign-off | **CAVEAT** — replace local keystore; confirm asset rights |

### Phase 10 verdict

**PASS WITH CAVEATS** — release packages build, analyze/tests are clean, and shipping hygiene (branding, signing wiring, docs, dead-code cleanup) is in place. **Not declared fully production-ready** until physical-device install acceptance, LAN matrix, FPS soaks, real audio (or explicit product accept of silent stubs), and store/legal sign-off are completed.

Web `src/` was **not** modified.

---

## Phase 9 — Advanced Performance & Long-Session Stability

### Delivered

- Wired **Auto / High / Balanced / Battery** graphics profiles to lite FX, particle/floater caps, filter quality, paint compositor, catch-up caps
- Renderer: reused Paints, incremental paint bake, viewport culling, roster atlas warm, name label cache
- Sim: in-place shot/lob/FX compaction, suspension catch-up reset, terrain cache across rematches
- Pathfinding: reused A* scratch buffers
- Input: touch knob `setState` throttle (controls still update every move)
- Net: bounded TCP send queue (48), incremental recv buffer
- `docs/PERFORMANCE.md` + `test/game/perf_phase9_test.dart` with **honest sim-CPU timings** (not fabricated FPS)

### Validation

| Check | Result |
|-------|--------|
| `flutter analyze` | **PASS** (0 issues) |
| `flutter test` | **PASS** (73/73) |
| 10-map sim step p95 (agent host CPU) | **PASS** — all maps p95 ≪ 12 ms (see `docs/PERFORMANCE.md`) |
| 30 consecutive short matches (sim) | **PASS** |
| Device 60 FPS / 1% lows / 30m–8h soaks / 4p LAN | **CAVEAT** — requires profile/release on physical Android + Windows |

### Phase 9 verdict

**PASS WITH CAVEATS** — optimizations and graphics profiles are implemented and covered by automated sim/regression checks. Device FPS, memory soaks, and long-session acceptance targets remain for on-device DevTools measurement; do not treat CI sim timings as 60 FPS proof.

Web `src/` was **not** modified.

---

## Phase 8 — Native Offline Cross-Platform LAN Multiplayer

### Delivered

- Replaced PeerJS with **UDP discovery** (`SPLATIK1`, port **28765**) + **TCP** line-delimited JSON rooms (**28766**/ephemeral)
- Cross-platform room session: host / join-by-code / join-by-address / QR (`splatik://join?code=&ip=&port=`)
- Max **4** players; capacity kick; room codes; host-authoritative sim
- `RemoteInputs` + `GuestSync` + `makeSnapshot` @ SNAP_HZ 30; seq / prediction / interpolation; ping + disconnect / leave
- Lobby / join / gameplay LAN chip preserved; Android Wi‑Fi/multicast + deep-link intent; `docs/LAN.md` (firewall/hotspot)
- Unit tests: protocol roundtrip, RemoteInputs, RoomSession loopback

### Validation

| Check | Result |
|-------|--------|
| `flutter analyze` | **PASS** (0 issues) |
| `flutter test` | **PASS** (66/66) |
| Protocol / netsync unit tests | **PASS** |
| Android permissions + join intent | **PASS** (manifest) |
| Windows firewall docs | **PASS** (`docs/LAN.md`) |
| Android↔Android / Win↔Win / cross / offline / 2–4p device matrix | **CAVEAT** — requires physical devices on shared LAN/hotspot (not runnable in this CI/agent host) |
| Delay / jitter / packet-loss soak + repeated matches on devices | **CAVEAT** — same |

### Phase 8 verdict

**PASS WITH CAVEATS** — native offline LAN stack is implemented, wired through lobby/join/gameplay, and covered by automated tests. Exit criteria that need real Android/Windows devices on a shared Wi‑Fi/hotspot (no internet) remain for on-device confirmation.

Web `src/` was **not** modified.

---

## Phase 7 — Game Modes, Bot AI, Tournament & Match Progression

### Delivered

- All four modes with original rules: **Tag Rush**, **Last Splash**, **Duo Dash**, **One Pop**
- Difficulties **Chill / Standard / Challenge** with original skill tables
- Bot pathfinding budget (max 2 A* per sim step) + path reuse / deferred repath
- SPLATIK Cup: best-of-3 / first-to-2, `advanceCupFromResult` (idempotent), standings UI
- Results rankings/stats, rematch, cup standings, setup/menu navigation
- `endMatchToMenu` clears stale match state (no leftover session timers)
- Match SFX stubs gated by mute/volume (`playGameEvents`); flame_audio still blocked

### Validation

| Check | Result |
|-------|--------|
| Tag Rush / One Pop / Last Splash / Duo Dash wins | **PASS** |
| Chill vs Challenge skill params | **PASS** |
| Bot-only 45s seaside + pathBudget | **PASS** |
| Cup champion after 2 wins + idempotent advance | **PASS** |
| All ModeId targets match data.ts | **PASS** |
| Every map boots into play | **PASS** |
| Stress: 10 maps × 3 difficulties × 8s | (suite) |
| `flutter test` / `flutter analyze` | **PASS** |
| LAN multiplayer | **DONE** — see Phase 8 |

### Phase 7 verdict

**PASS** — solo modes, bots, Cup, results, and progression validated.

Web `src/` was **not** modified.
