# Phase 26 — Post-Release Maintenance & Continuous Performance Improvement

**Baseline product:** SPLATIK **v1.0.0** (feature freeze — [FEATURE_FREEZE.md](FEATURE_FREEZE.md))  
**Maintenance build:** `1.0.0+26`  
**Channel (stable):** `release`  
**Branch (stable):** `release/1.0.0`  
**Status:** Maintenance program **ESTABLISHED** — does **not** change Phase 19/25 certification (**NOT READY**).

## Purpose

Keep the stable v1.0.0 line shippable for patch/hotfix work without:

- New gameplay features on the stable channel
- Unreproduced “fixes”
- Untested dependency bumps
- Performance regressions vs [PERFORMANCE_BENCHMARK.md](PERFORMANCE_BENCHMARK.md)
- Mixing experimental work into `release`

## Operating rules

1. **Monitor & investigate** reported bugs and performance issues (see [BUG_TRIAGE.md](BUG_TRIAGE.md)).
2. **Prioritize** crashes, freezes, input delays, multiplayer desync, memory leaks — before polish.
3. **Reproduce** before coding a fix; attach reproduction notes to the changelog entry.
4. **Backward compatibility** with supported devices in [SYSTEM_REQUIREMENTS.md](SYSTEM_REQUIREMENTS.md) / [PHASE17_DEVICE_COMPAT.md](PHASE17_DEVICE_COMPAT.md).
5. **Preserve** original visual identity and gameplay mechanics (frozen catalogs).
6. **Dependency updates** only after compatibility testing (analyzer + tests + Android/Windows release builds + smoke scenarios).
7. **Versioned releases** + [CHANGELOG.md](CHANGELOG.md) for every published build.
8. **Experimental** work stays off stable — [EXPERIMENTAL.md](EXPERIMENTAL.md).
9. **Rollback-ready** packages for every published build — [ROLLBACK.md](ROLLBACK.md).

## Stable vs experimental

| Lane | Branch pattern | `kAppChannel` | Allowed changes |
|------|----------------|---------------|-----------------|
| Stable | `release/1.0.0`, `hotfix/1.0.x` | `release` | Bug/perf/security fixes; docs; packaging |
| Experimental | `experimental/*` | `experimental` | Prototypes, audio trials, new features |

Stable patches stay on **1.0.x** / build `+N`. Breaking or feature work goes experimental until explicitly promoted.

## Every-update validation (mandatory)

Run [MAINTENANCE_VALIDATION.md](MAINTENANCE_VALIDATION.md) / `scripts/maintenance_gate.ps1`.

Do **not** publish an update that introduces unresolved critical defects or measurable gameplay performance regressions against the Phase 19/22 host benchmarks.

## Related docs

| Doc | Role |
|-----|------|
| [BUG_TRIAGE.md](BUG_TRIAGE.md) | Severity, reproduction, fix order |
| [CHANGELOG.md](CHANGELOG.md) | Versioned history |
| [EXPERIMENTAL.md](EXPERIMENTAL.md) | Isolation of unstable work |
| [ROLLBACK.md](ROLLBACK.md) | Archive + rollback procedure |
| [MAINTENANCE_VALIDATION.md](MAINTENANCE_VALIDATION.md) | Gate checklist |
| [CERTIFICATION.md](CERTIFICATION.md) | Production READY still gated by B1–B7 |
| [KNOWN_LIMITATIONS.md](KNOWN_LIMITATIONS.md) | Open product limitations |

## Phase 26 deliverables (tooling)

| Item | Path |
|------|------|
| Maintenance gate | `scripts/maintenance_gate.ps1` |
| Release archive | `scripts/archive_release.ps1` |
| Catalog test | `test/release/phase26_maintenance_test.dart` |
