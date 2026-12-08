# SPLATIK — Performance Benchmark Report

**Candidate:** `1.0.0+26` (Phases 1–26 end-to-end audit refresh)  
**Host:** Acer Extensa 215-51G (Windows 10, i5-10210U, 8 GB, UHD + MX230)  
**Method:** Automated CPU simulation / unit harnesses — **not** device GPU FPS unless noted.

## Executed (host) — audit 2026-12-08

| Benchmark | Source | Result (representative) |
|-----------|--------|-------------------------|
| Input edge stress (~5 min @ 60 Hz samples) | `perf_phase13_test` | ~17 µs/sample host; edges one-shot (18k frames) |
| Map activity soak (10 maps × 10 s @ 60 Hz) | `perf_phase13_test` | avg **0.139 ms**, p95 **0.250 ms**, p99 1.369 ms |
| Phase 9 map step samples | `perf_phase9_test` | per-map avg ~0.12–0.43 ms (180 samples) |
| 30 min accelerated sim (108k steps) | `phase15_stability_test` | wall ~12 s; peaks bounded; rematches OK |
| 100 rematch createGame cycles | `phase15_stability_test` | avg **~16 ms**/cycle (host load variance vs earlier ~7 ms) |
| Auto graphics step-down | `perf_phase9` / Phase 17 | forceDown / FPS controller **PASS** |
| Windows release process RSS (menu boot ~8 s) | Audit spot sample | WS **~396 MB**, Private **~402 MB** |

Host sim cost remains well under a 16.7 ms frame budget on this machine. Rematch cycle wall time varies with host load; suite still **PASS**.

These numbers prove **simulation cost on the CI host**, not that a phone holds 60 FPS.

## NOT RUN (required for READY)

| Benchmark | Status |
|-----------|--------|
| Android low/mid/high DevTools FPS / 1% lows | **NOT RUN** (`adb devices` empty) |
| Windows iGPU vs dGPU 1080p/1440p match FPS | **NOT RUN** |
| LAN host+guest FPS under load | **NOT RUN** |
| Wall-clock 2 h / 8 h / 24 h memory RSS | **NOT RUN** |
| Thermal throttling on device | **NOT RUN** |
| Physical multitouch / input latency (ms) | **NOT RUN** |

Template for device capture: [PERFORMANCE.md](PERFORMANCE.md).

## Verdict

**Host automated performance: PASS** (no measurable regression vs established host gates).  
**Device performance certification: incomplete → blocks production READY.**
