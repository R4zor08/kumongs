# Changelog

All notable changes to the SPLATIK Flutter/Flame client are documented here.  
Format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).  
Versioning: stable **1.0.x** + integer build (`pubspec` `versionName+buildNumber`).

## [Unreleased]

—

---

## [1.0.0] — build 27 — 2026-12-09

### Changed

- Bot difficulties: **Easy / Normal / Hard / Insane** (Flutter + web; legacy LAN wire accepted).
- Real local audio: bundled WAV clips + `audioplayers` (mute / master / music / SFX).

### Notes

- See [ENHANCEMENT_DIFFICULTY_AUDIO.md](ENHANCEMENT_DIFFICULTY_AUDIO.md).
- Production certification still **NOT READY** pending device matrix.

---

## [1.0.0] — build 26 — 2026-12-08

### Added

- Post-release maintenance docs and scripts (`PHASE26_MAINTENANCE`, `BUG_TRIAGE`, `EXPERIMENTAL`, `ROLLBACK`, `MAINTENANCE_VALIDATION`).
- `scripts/maintenance_gate.ps1` — required validation before stable publish.
- `scripts/archive_release.ps1` — rollback-ready package snapshots under `releases/archive/`.
- Catalog test `test/release/phase26_maintenance_test.dart`.

### Validation

- Phases 1–26 E2E audit: analyze/tests/integration/packaging **PASS**; declaration **NOT READY** ([FINAL_VALIDATION.md](FINAL_VALIDATION.md)).

### Notes

- Gameplay/feature set unchanged (still frozen).
- Production certification remains **NOT READY** ([CERTIFICATION.md](CERTIFICATION.md)).

---

## [1.0.0] — build 25 — 2026-12-08

### Packaging

- Official v1.0.0 candidate APK / AAB / Windows Setup / portable ZIP + source backup (Phase 25).
- Certification verdict: **NOT READY**.

See [RELEASE_NOTES.md](RELEASE_NOTES.md) and [OFFICIAL_RELEASE_v1.0.0.md](OFFICIAL_RELEASE_v1.0.0.md).

---

## [1.0.0] — build 21–24 — 2026-12-08

Professional packaging (21), device acceptance attempt (22 — **FAIL**), fault tolerance (23), CI gates (24). Details in phase docs and [RELEASE_NOTES.md](RELEASE_NOTES.md).

---

## [1.0.0] — build 20 — 2026-12-08

Feature freeze. See [FEATURE_FREEZE.md](FEATURE_FREEZE.md).
