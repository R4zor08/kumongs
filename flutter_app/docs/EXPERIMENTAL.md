# SPLATIK — Experimental vs Stable (Phase 26)

## Stable release line

- **Product version:** `1.0.0` (patches `1.0.x` when needed)
- **Channel:** `release` (`lib/core/build_info.dart` → `kAppChannel`)
- **Branch:** `release/1.0.0` (+ short-lived `hotfix/*`)
- **Allowed:** crash/perf/security fixes, documentation, packaging/signing hygiene
- **Forbidden:** new modes, characters, maps, protocols, UI redesigns, experimental audio stacks

Feature freeze remains the gameplay contract: [FEATURE_FREEZE.md](FEATURE_FREEZE.md).

## Experimental lane

| Rule | Detail |
|------|--------|
| Branch | `experimental/<topic>` only |
| Channel | Set `kAppChannel = 'experimental'` and a distinct version label (e.g. `1.1.0-exp.N`) |
| Packages | Never overwrite `dist/SPLATIK-*-1.0.0.*` stable names; use `SPLATIK-*-experimental-*` |
| Merge to stable | Only after maintenance validation + product decision; changelog must list promotion |
| CI | May run reduced gates; **must not** auto-publish as stable |

Examples of experimental work: `flame_audio` integration, new netcode, golden screenshot suites, store listing experiments.

## Promotion checklist

1. Maintenance gate PASS on the promotion commit.
2. No new P0–P2 defects vs stable baseline.
3. Perf harnesses not regressing vs benchmark doc.
4. Rollback archive of previous stable retained.
5. Changelog section for the promoted version.
