# SPLATIK — Bug Triage & Investigation (Phase 26)

## Priority order (stable channel)

| P | Class | Examples | SLA intent |
|---|-------|----------|------------|
| P0 | Crash / freeze / data loss | Hard crash, ANR-style hang, corrupt settings wipe | Immediate hotfix candidate |
| P1 | Input delay / controls unusable | Stick lag, missed one-shots, stuck keys | Hotfix or next patch |
| P2 | Multiplayer desync | Host/guest score diverge, ghost players, stuck lobby | Next patch; block release if new |
| P3 | Memory leak / long-session degradation | RSS climb, GC thrash, texture growth | Patch after repro + soak |
| P4 | Perf regression | FPS/step time worse than [PERFORMANCE_BENCHMARK.md](PERFORMANCE_BENCHMARK.md) | Block ship until restored |
| P5 | Non-critical polish | UI typo, cosmetic | Backlog |

Open Phase 19 certification gaps (audio stubs, device matrix, etc.) are tracked in [CERTIFICATION.md](CERTIFICATION.md) — they are **not** silent; do not treat them as “fixed by silence.”

## Reproduction before fix

1. Capture: platform, build (`kAppBuildLabel`), steps, expected vs actual.
2. Prefer minimal solo or LAN repro; note map/mode/character.
3. Confirm on **current** stable build; note if only on experimental.
4. For perf: compare host harnesses (`perf_phase13_test`, `phase15_stability_test`) and any device FPS notes.
5. For LAN: host+guest same build; record disconnect reason from UI/diagnostics (PII scrubbed).

**No fix lands without a written reproduction** in the PR/changelog (or “cannot reproduce — monitoring” with evidence).

## Investigation checklist

- [ ] Severity assigned (P0–P5)
- [ ] Reproduced (or explicitly cannot-reproduce)
- [ ] Root cause hypothesis
- [ ] Fix scoped to stable rules (no feature creep)
- [ ] Regression tests added when practical
- [ ] `maintenance_gate.ps1` PASS before merge to stable
- [ ] Changelog entry under Unreleased / next version

## Feedback intake

Use [BETA_FEEDBACK_TEMPLATE.md](BETA_FEEDBACK_TEMPLATE.md) for structured reports. Scrub IPs, emails, nicknames before filing (see Phase 23 diagnostics rules).
