# SPLATIK Performance — Phases 9 & 13

## Phase 13 focus (smoothness, pacing, input)

| Area | Change |
|------|--------|
| HUD rebuilds | `MatchHudNotifier` + `visuallyEquals` — gameplay `GameWidget` no longer rebuilds on every 10 Hz HUD tick |
| Frame pacing | Fixed 60 Hz sim retained; leftover `alpha` extrapolates fighters/shots for 90/120/144 Hz displays |
| Input | Roll/lob edges apply on the **first** fixed substep only after hitch catch-up; held fire/move/aim continue; 5‑min edge stress harness |
| Guest LAN | Snapshots coalesced → apply once per frame; guest prediction uses same `FixedTimestep` |
| Render | Viewport-clipped paint `saveLayer`; reused frame/fighter paints; floater `TextPainter` cache; opaque `parseHex` cache |
| Warm | `AssetManager.preloadMatch` from gameplay entry (async, non-blocking) |
| Quality | Auto/High/Balanced/Battery unchanged in rules; Auto still drops FX cost under load |

Gameplay damage, cooldowns, win conditions, and bot skill tables are **unchanged**.

## How to measure

```bash
cd flutter_app
flutter test test/game/perf_phase9_test.dart --reporter expanded
flutter test test/game/perf_phase13_test.dart --reporter expanded
flutter build windows --profile   # or: flutter run --profile -d windows / <android>
```

Sim/`step()` timings are **host CPU only** — not GPU frame time, not device FPS.

### Device / DevTools (required for 60 FPS acceptance)

On each supported device, use **profile or release**:

1. Flutter DevTools → Performance: avg FPS, 1% lows, p95/p99 frame ms  
2. All 10 maps; max bots; rapid roll/spray; twin-stick multitouch ≥ 5 min  
3. Continuous move+aim; watch for progressive input delay / memory growth  
4. Fill the template below — do **not** treat CI sim ms as 60 FPS proof  

```
Device:
OS / build:
Preset (Auto/High/Balanced/Battery):
Scenario:
Duration:
Avg FPS:
1% low FPS:
p95 frame ms:
p99 frame ms:
Peak RSS / Dart heap:
Input notes:
Stutters investigated:
```

---

## Measured evidence (agent host — 2026-12-08)

### Phase 13 — after optimization (`perf_phase13_test.dart`)

**Input edge stress** (simulated 5 minutes @ 60 Hz = 18 000 frames; simultaneous move+aim; roll+lob edge every frame, cleared next sample):

| Metric | Value |
|--------|------:|
| Frames | 18000 |
| Edges delivered | 18000 roll + 18000 lob |
| Wall clock | ~141–156 ms |
| Avg µs / sample pair | ~7.8–8.7 |

**Max-activity sim soak** — Tag Rush, Challenge, firing + periodic roll/lob, 600 steps (~10 s) × 10 maps after countdown:

| Map | avg ms | p95 ms | p99 ms | max ms |
|-----|-------:|-------:|-------:|-------:|
| seasideMarket | 0.226 | 0.390 | 2.504 | 17.305 |
| barangayPlaza | 0.072 | 0.150 | 0.665 | 2.416 |
| bambooForest | 0.053 | 0.126 | 0.267 | 0.582 |
| volcanicIsland | 0.050 | 0.098 | 0.196 | 2.549 |
| midnightFiesta | 0.056 | 0.122 | 0.308 | 0.700 |
| pirateHarbor | 0.043 | 0.100 | 0.219 | 0.335 |
| crystalCavern | 0.043 | 0.084 | 0.179 | 1.323 |
| riceTerrace | 0.050 | 0.102 | 0.261 | 0.487 |
| coconutBeach | 0.040 | 0.076 | 0.157 | 1.243 |
| waterPark | 0.043 | 0.088 | 0.244 | 0.454 |
| **all maps (6000 steps)** | **0.046** | **0.096** | **0.231** | **1.323** |

Soft CI guard: per-map and aggregate sim **p95 &lt; 12 ms**. Aggregate p95 **0.096 ms** ≪ 16.67 ms frame budget (CPU headroom for render/input).

**Display-rate pacing check:** 120 Hz wall frames over 1 s → exactly **60** fixed sim steps (gameplay speed independent of refresh).

**Windows profile binary:** `flutter build windows --profile` → `build/windows/x64/runner/Profile/splatik.exe` (smoke-launched).

### Phase 9 baseline (sim CPU, earlier same day)

Challenge / 4 fighters / 180 steps (warm-up excluded) — see historical table in git history; latest Phase 9 re-run on same host after Phase 13 still p95 ≪ 12 ms (e.g. seaside ~0.86 ms p95).

### Device FPS / 1% lows / input latency (physical Android + Windows)

| Check | Status |
|-------|--------|
| Physical Android profile/release FPS matrix | **Not executed in this agent environment** |
| Windows DevTools frame chart (interactive soak) | **Not captured** — profile build verified only |
| 5‑min on-device action-button soak | **Simulated** via input harness; device soak pending |

Until DevTools numbers are filled in the template above, **do not claim stable 60 FPS on devices**.

---

## Windows / Android tips

- Prefer **profile** or **release** for FPS (`flutter run --profile`)
- Battery preset skips full paint tint path cost and cuts particles  
- Auto starts High and steps down after ~1.5 s below ~50 FPS; steps up after ~6 s above ~57 FPS  
- Stuck sticks: focus loss / app pause calls `releaseAllHeld`; touch cancel clears knobs  
