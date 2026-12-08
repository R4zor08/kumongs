# Phase 22 — Physical Device Release Acceptance Testing

**Candidate:** `1.0.0+21` (APK / Windows ZIP from Phase 21)  
**Date:** 2026-12-08  
**Overall phase result:** **FAIL** (acceptance incomplete)  
**Release ready:** **NO**

Critical mandatory scenarios remain **NOT RUN** (Android device, 4P LAN, DevTools FPS). Do **not** treat SPLATIK as production-ready.

---

## Device inventory

### Windows (executed — partial)

| Field | Value |
|-------|-------|
| Machine | Acer Extensa 215-51G |
| OS | Windows 10 Home 10.0.19045 (x64) |
| CPU | Intel Core i5-10210U @ 1.60 GHz (4C/8T) |
| RAM | 8 GB (≈8023 MB reported) |
| GPU | Intel UHD Graphics + NVIDIA GeForce MX230 |
| Build under test | `SPLATIK-windows-x64-1.0.0.zip` extracted to `%LOCALAPPDATA%\SPLATIK-p22` |
| Product version | `1.0.0+21` (`splatik.exe`) |

### Android (not available)

| Field | Value |
|-------|-------|
| `adb devices` | **empty** |
| Flutter devices | Windows / Chrome / Edge only |
| APK | Present: `dist/SPLATIK-android-1.0.0.apk` — **not installed on hardware** |

**Blocked:** all Android physical scenarios, cross-platform 4P LAN, mobile hotspot matrix.

---

## Scenario results

| # | Scenario | Platform | Result | Evidence |
|---|----------|----------|--------|----------|
| 1 | Launch without internet | Windows | **PASS (soft)** | Release `flutter_assets` show **0** `http(s)://` refs in sampled manifests; idle process had **no** established TCP connections; app launched from local ZIP |
| 2 | Every game mode + map | Windows UI | **NOT RUN** (full matrix) | Automated host suite covers modes/maps (**PASS** unit); interactive play-through of all 10×4 **not** completed on device |
| 3 | Every character + animation | Windows UI | **PARTIAL** | Main menu showed **MANGO** art + CHANGE SPLATTER; full roster/anim soak **NOT RUN** interactively |
| 4 | Complete SPLATIK Cup | Windows UI | **NOT RUN** | Cup entry not exercised on device; Cup logic covered by automated tests only |
| 5 | All settings + navigation | Windows UI | **PARTIAL** | Main menu → **PLAY!** → **CHOOSE HOW TO PLAY** (Solo / Host / Join) verified via screenshot; Settings screens **NOT RUN** end-to-end |
| 6 | Simultaneous move/aim/roll/ability | Windows | **NOT RUN** (device) | Host input edge harness **PASS** (automated); live twin-stick on release window inconclusive (desktop focus contention) |
| 7 | Rapid repeated presses | Windows | **NOT RUN** (device) | Automated edge stress **PASS**; SendKeys SPACE stress aborted (`ArgumentException`) |
| 8 | 4P cross-platform LAN | — | **NOT RUN** | Requires ≥2 physical endpoints; none attached besides single Windows host |
| 9 | Mobile hotspot + Wi‑Fi | — | **NOT RUN** | No second device / hotspot trial |
| 10 | Interruptions + window resize | Windows | **PARTIAL** | App remained **Responding=True** during session; F11 toggle attempted; systematic interrupt matrix **NOT RUN** |
| 11 | Extended gameplay + rematch restarts | Host automated | **PASS** | `phase15_stability` + maps/modes/bots suites — see logs |
| 12 | Android APK acceptance | Android | **NOT RUN** | No device |

---

## Performance measurements

### A) Release process (Windows, interactive session)

| Metric | Value |
|--------|------:|
| Working set (steady) | ~45 MB |
| Private bytes (steady) | ~317 MB |
| Peak working set | **~412 MB** |
| CPU time accumulated | ~171 s (session) |
| Responding | True |
| Idle TCP to remote | none observed |

**Notes:** Peak WS ~412 MB warrants watching on 3–4 GB Android targets; not a confirmed leak without a wall-clock soak with DevTools. No GPU frame-time / FPS counter was captured from the release binary (Flutter DevTools not attached to release sideload).

### B) Host automated sim (same machine, compared to Phase 19/20)

| Benchmark | Prior (Phase 20) | Phase 22 re-run | Delta |
|-----------|------------------|-----------------|-------|
| `p13_all_maps` avg step | ~0.115 ms | **0.096 ms** | Similar / slightly better |
| `p13_all_maps` p95 | ~0.251 ms | **0.204 ms** | Similar |
| Automated suite subset | PASS | **PASS** (24 tests in batched file) | OK |

These are **CPU sim** timings, **not** on-screen FPS.

### C) Required device perf still missing

| Metric | Status |
|--------|--------|
| Avg FPS / 1% lows (Windows release) | **NOT MEASURED** |
| Frame pacing / input latency (instrumented) | **NOT MEASURED** |
| Android FPS / RSS / thermal | **NOT RUN** |
| LAN RTT under 4P load | **NOT RUN** |

---

## Freezes / stutters investigated

| Observation | Investigation | Outcome |
|-------------|---------------|---------|
| Desktop focus stealing during Computer Use clicks | Click occasionally hit IDE/browser behind game | Test harness issue; not classified as game freeze |
| Brief black inset after one QUICK START click attempt | Subsequent focus lost to other apps; process stayed alive/Responding | **Inconclusive** — not reproduced as a hard freeze with clean focus |
| SendKeys `{SPACE}` ArgumentException | WScript.Shell limitation / focus | Tooling issue |

No confirmed reproducible game freeze/stutter log with GPU frame capture.

---

## Logs

| File | Contents |
|------|----------|
| [logs/phase22_automated.log](logs/phase22_automated.log) | Extended automated gameplay/perf suite |
| [logs/phase22_windows_process.txt](logs/phase22_windows_process.txt) | Process snapshot |

---

## Verdict

| Gate | Result |
|------|--------|
| Windows release launches & shows branded menus | **PASS** |
| Windows full acceptance matrix | **FAIL** (incomplete) |
| Android physical acceptance | **FAIL** (blocked — no device) |
| Perf vs prior benchmarks (host sim) | **PASS** (no regression signal) |
| Device FPS / memory / LAN acceptance | **FAIL** (not measured / not run) |
| **Declare release ready?** | **NO** |

### Phase 22 status: **FAIL**

Re-run when at least: (1) one supported Android phone, (2) second LAN endpoint, (3) DevTools or HUD FPS logging on release/profile builds for High + Battery presets.
