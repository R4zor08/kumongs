# SPLATIK — Performance Benchmark Report (Phase 19)

**Candidate:** `1.0.0+21` (Phase 22 refresh)  
**Host:** Acer Extensa 215-51G (Windows 10, i5-10210U, 8 GB, UHD + MX230)  
**Method:** Automated CPU simulation / unit harnesses — **not** device GPU FPS unless noted.

## Executed (host)

| Benchmark | Source | Result (representative) |
|-----------|--------|-------------------------|
| Input edge stress (~5 min @ 60 Hz samples) | `perf_phase13_test` | ~20 µs/sample host; edges one-shot |
| Map activity soak (10 maps × 10 s @ 60 Hz) | `perf_phase13_test` | Phase 22: avg **0.096 ms**, p95 **0.204 ms**, p99 0.524 ms |
| Windows release process RSS (interactive) | Phase 22 process sample | Steady WS ~45 MB; private ~317 MB; **peak WS ~412 MB** |
| Phase 9 map step samples | `perf_phase9_test` | Similar host step timings |
| 30 min accelerated sim (108k steps) | `phase15_stability_test` | Wall ~5 s; entity caps held; rematches OK |
| 100 rematch createGame cycles | `phase15_stability_test` | ~7 ms/cycle avg |
| Auto graphics step-down | `perf_phase9` / Phase 17 | forceDown / FPS controller **PASS** |

These numbers prove **simulation cost on the CI host**, not that a phone holds 60 FPS.

## NOT RUN (required for READY)

| Benchmark | Status |
|-----------|--------|
| Android low/mid/high DevTools FPS / 1% lows | **NOT RUN** |
| Windows iGPU vs dGPU 1080p/1440p FPS | **NOT RUN** |
| LAN host+guest FPS under load | **NOT RUN** |
| Wall-clock 2 h / 8 h / 24 h memory RSS | **NOT RUN** |
| Thermal throttling on device | **NOT RUN** |

Template for device capture: [PERFORMANCE.md](PERFORMANCE.md).

## Verdict

**Host automated performance: PASS for CI gates.**  
**Device performance certification: still incomplete (Phase 22 FAIL) → blocks production READY.**
