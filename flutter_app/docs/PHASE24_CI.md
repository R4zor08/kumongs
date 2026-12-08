# Phase 24 — Automated Testing & Continuous Integration

**Version:** `1.0.0+23`  
**Date:** 2026-12-08  
**Git:** version-controlled (`release/1.0.0` / `main`)

## What was established

| Area | Location |
|------|----------|
| CI workflow | [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml) |
| Local gate | `scripts/ci_gate.ps1` |
| Secret scan | `scripts/secret_scan.ps1` / `.sh` |
| Integration smoke | `integration_test/app_boot_smoke_test.dart` |
| Suite catalog test | `test/release/phase24_ci_catalog_test.dart` |

### Pipeline stages

1. **Secret scan** — blocks tracked `key.properties` / keystores / password patterns  
2. **`dart format`** — `--set-exit-if-changed`  
3. **`flutter analyze`**  
4. **`flutter test`** — unit, widget, gameplay sim, collision, LAN protocol/sync, perf, fault  
5. **`flutter test integration_test`** — boot smoke  
6. **Android** APK + AAB (optional GitHub Secrets signing)  
7. **Windows** release ZIP artifact  
8. **release-gate** — fails unless quality + android + windows all succeed  

Failed quality/builds **cannot** pass the release-gate job.

### Signing credentials

| Store | Policy |
|-------|--------|
| `android/key.properties` | gitignored; never commit |
| `android/keystore/*.jks` | gitignored |
| CI | `SPLATIK_KEYSTORE_BASE64`, `SPLATIK_STORE_PASSWORD`, `SPLATIK_KEY_PASSWORD`, `SPLATIK_KEY_ALIAS` as **GitHub Secrets** only |

### Local commands

```powershell
cd flutter_app
.\scripts\secret_scan.ps1
.\scripts\ci_gate.ps1 -SkipBuilds          # format/analyze/test
.\scripts\ci_gate.ps1                      # + APK + Windows zip
.\scripts\ci_gate.ps1 -WithControlledFailure -SkipBuilds  # must FAIL
```

## Validation evidence (this phase)

Recorded in [TEST_RESULTS.md](TEST_RESULTS.md) / `docs/ci/gate-*.log` after local gate execution:

| Check | Expected |
|-------|----------|
| Controlled failure injection | Gate **FAIL** / release blocked |
| Restored suite | Gate **PASS** |
| Secret scan | **PASS** (no tracked credentials) |
| Android/Windows artifacts | Present under `dist/` when builds enabled |

## Exit criteria

Future changes must clear the CI quality job (and release-gate when packaging) before promotion to a release candidate. Production certification (Phase 19) and physical device acceptance (Phase 22) remain separate gates.
