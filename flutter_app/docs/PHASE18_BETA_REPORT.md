# Phase 18 — Real-World Beta Testing Report

**Build under test:** `1.0.0-beta.18` (+18)  
**Channel:** beta  
**Prepared:** 2026-12-08  

## Honesty statement

No external human beta participants were enrolled in this environment.  
**Player feedback = NOT OBTAINED.**  
**Human scenario matrix = NOT RUN.**  
Do not treat this document as a completed community beta sign-off.

---

## Artifacts

| Artifact | How to produce | Notes |
|----------|----------------|-------|
| Android APK | `flutter build apk --release` → copy | **Built:** `dist/SPLATIK-android-1.0.0-beta.18.apk` (~83 MB) |
| Windows ZIP | `flutter build windows --release` + zip | **Built:** `dist/SPLATIK-windows-x64-1.0.0-beta.18.zip` (~42 MB) |
| Feedback form | [BETA_FEEDBACK_TEMPLATE.md](BETA_FEEDBACK_TEMPLATE.md) | Severity + repro + privacy rules |
| In-app dump | Settings → Accessibility → **Copy diagnostics** | No nickname / IP / room codes |

## Diagnostics delivered

- Versioned beta build label (`lib/core/build_info.dart`)
- Ring-buffer journal + breadcrumbs (routes, match mode/map/difficulty only)
- Flutter / platform errors logged and crumb’d
- Sanitizer redacts emails, IPv4, room-code-like tokens

## Automated beta scenarios (executed)

| Scenario | Result |
|----------|--------|
| Solo × all bot difficulties | **PASS** (unit) |
| All characters × all maps boot/step | **PASS** (unit) |
| All four modes produce a result | **PASS** (unit) |
| Cup multi-round + idempotent advance | **PASS** (unit) |
| Rapid simultaneous roll/lob edges | **PASS** (unit) |
| Rematch / restart createGame loop ×25 | **PASS** (unit) |
| Room host create/leave ×6 | **PASS** (unit) |
| Diagnostics privacy redaction | **PASS** (unit) |
| 4P cross-platform LAN with people | **NOT RUN** |
| Extended human sessions | **NOT RUN** |
| Actual tester feedback intake | **NOT RUN** |

## Issue triage board

### Critical / High — unresolved

| ID | Issue | Status |
|----|-------|--------|
| — | *(none confirmed from automated suite)* | — |

### Known limitations (not regressions; tracked, not “fixed as defects”)

| ID | Severity | Issue | Notes |
|----|----------|-------|-------|
| L-AUDIO | Medium | Synthesized SFX/music stubbed | `flame_audio` / VS C++20 blocker; mute/volume still gate |
| L-DEVICE | High* | Physical device FPS / soak / interrupt matrix | Phase 17 matrix **NOT RUN**; *priority for human beta* |
| L-LAN4 | High* | 4P Android↔Windows LAN soak | Simulated LAN unit tests pass; physical **NOT RUN** |
| L-HUMAN | — | Community beta feedback | **NOT OBTAINED** |

\*High for release readiness; not an unresolved *code defect* with a failing repro in CI.

### Closed / mitigated in beta prep

| ID | Issue | Resolution |
|----|-------|------------|
| B-PRIV | Bootstrap logged nickname | Removed from boot log; diagnostics omit nickname |
| B-DIAG | No exportable crash context | `DiagnosticJournal` + Copy diagnostics |
| B-VER | Unclear beta channel | `1.0.0-beta.18+18` + channel constant |

## Regression

After diagnostic / versioning changes: run `flutter analyze` and `flutter test` (full suite).  
Significant future fixes must re-run the Phase 18 scenario file:

```bash
flutter test test/release/phase18_beta_scenarios_test.dart
```

## Exit criteria checklist

| Criterion | Status |
|-----------|--------|
| Installable versioned beta builds prepared (script + version) | **PASS** (build job may be run separately) |
| Local diagnostic logging | **PASS** |
| Structured bug/feedback template; minimal PII | **PASS** |
| Issues organized by severity | **PASS** (board above) |
| Critical/High *code* defects from automation unresolved | **None open** |
| Human tester feedback obtained | **NOT RUN / NOT OBTAINED** |
| All critical/high from *human* beta resolved | **N/A** until feedback exists |

## Verdict

**PASS WITH CAVEATS** — beta packaging, diagnostics, templates, and automated scenario regression are ready. Real-world human beta and physical LAN/device findings remain **outstanding**.
