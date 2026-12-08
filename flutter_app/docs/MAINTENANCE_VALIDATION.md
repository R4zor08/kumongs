# SPLATIK — Maintenance Validation Gate (Phase 26)

Run before merging to stable and before publishing any update.

## Automated (required)

```powershell
cd flutter_app
powershell -ExecutionPolicy Bypass -File scripts\maintenance_gate.ps1
# Faster loop (no native builds):
powershell -ExecutionPolicy Bypass -File scripts\maintenance_gate.ps1 -SkipBuilds
```

The gate enforces:

1. Secret scan  
2. `dart format` (set-exit-if-changed)  
3. `flutter analyze`  
4. Full `flutter test` (includes perf / LAN / fault / freeze catalogs)  
5. Unless `-SkipBuilds`: Android **release** APK + Windows **release** build  

## Manual / scenario checklist (required for publish)

| Scenario | Pass criteria |
|----------|---------------|
| Offline solo match | Start → play → result → rematch/menu without crash |
| Cup progression | Advance at least one round |
| Touch / keyboard controls | Move, aim, fire, roll, lob responsive (no stuck edges) |
| Android landscape fullscreen | Immersive landscape; no unintended portrait lock |
| Windows window + F11 | Visual parity smoke vs prior stable |
| LAN host/join | Same-build host+guest connect; leave shows clear reason |
| Settings heal | App recovers from corrupt prefs (Phase 23) |

Physical device items remain blocked until Phase 22 equipment is available — document **NOT RUN** rather than claiming PASS.

## Performance non-regression

| Harness | Baseline reference |
|---------|-------------------|
| `test/game/perf_phase13_test.dart` | [PERFORMANCE_BENCHMARK.md](PERFORMANCE_BENCHMARK.md) host step timings |
| `test/game/phase15_stability_test.dart` | Long-session / rematch cycles |

**Ship rule:** Do not release if these suites fail or if intentional threshold loosening is needed without a documented product decision.

## Ship blockers

- Any new unresolved **P0–P2** defect  
- Measurable gameplay performance regression vs established benchmarks  
- Analyzer / test / release-build failure  
- Stable package names overwritten without archive ([ROLLBACK.md](ROLLBACK.md))
