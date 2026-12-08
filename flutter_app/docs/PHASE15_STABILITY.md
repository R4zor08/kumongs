# Phase 15 — Long-Session Stability & Resource Management

## Goals

Keep SPLATIK stable across prolonged play: no leaked timers/sockets/listeners, bounded caches, rematch without duplicated game loops, and graceful handling of memory pressure / app lifecycle.

## Fixes delivered

| Area | Change |
|------|--------|
| Guest LAN leave | `leaveLanFully` always `leaveRoom()` then session reset; guest drop stops ping + TCP via `_stopGuestTransport` |
| Host peer map | `_lastGameSeq` pruned on guest drop; cleared on `leaveRoom` |
| Rematch paint | `ArenaRenderer.recycleBakedInto` before restart/dispose; `bindPools` + compact after bake |
| Label cache | LRU-ish cache capped at **64** TextPainters; `trimLabelCache` on rematch / memory pressure |
| Object pools | Free-list hard cap **512** per type |
| Memory pressure | `GameplayScreen.didHaveMemoryPressure` → `clearTerrainCache` + `trimTransientCaches` |
| Lifecycle | Suspend/resume already clears catch-up via `clock.reset()` + held inputs |

## Stress tests

| Test | Status | Notes |
|------|--------|-------|
| Automated: label cache cap | **RUN** | `phase15_stability_test.dart` |
| Automated: paint compact bound | **RUN** | baked splat objects &lt; 256 after compact |
| Automated: **100 rematch** cycles | **PASS** | avg ~7 ms/cycle; peak fighters 4 |
| Automated: map/character switching | **PASS** | 48 combinations |
| Automated: **~30 min sim** @ 60 Hz (108k steps) | **PASS** | wall ~5 s; step avg ~43 µs; 40 rematches; caps held |
| Automated: 2h-pattern block (extra 30 min sim) | **PASS** | wall ~6 s; continuous rematch loop |
| Automated: suspend/resume catch-up clamp | **PASS** | hitch ≤ maxSteps after reset |
| Automated: room host/join ×12 loopback | **PASS** | leave → idle |
| Wall-clock **30 min** continuous gameplay on device | **NOT RUN** | needs instrumented Android/Windows session |
| Wall-clock **2 h** continuous gameplay | **NOT RUN** | device soak |
| Wall-clock **8 h** automated gameplay | **NOT RUN** | device soak |
| Wall-clock **24 h** soak | **NOT RUN** | environment does not support overnight device soak here |
| App suspension/resumption on physical devices | **NOT RUN** | covered in-unit via clock reset only |
| DevTools FPS / RSS during device soaks | **NOT RUN** | record locally when running device soaks |

## How to re-run harness

```bash
cd flutter_app
flutter test test/game/phase15_stability_test.dart
```

Printed metrics (`rematch_x100`, `soak_30m_sim`, `soak_2h_pattern_block`) are host CPU step timings — **not** claimed device FPS.

## Exit criteria honesty

Automated rematch, map/char switching, room host/join, accelerated 30-minute simulation, and lifecycle unit coverage must pass. Multi-hour **wall-clock** device soaks remain **NOT RUN** until executed on target hardware with memory/FPS logging.
