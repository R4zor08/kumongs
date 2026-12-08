# Phase 11 — Post-Development Source Audit

**Date:** 2026-12-08  
**Scope:** `flutter_app/lib` + platform configs  
**Verdict:** **PASS WITH CAVEATS** (see `MIGRATION_STATUS.md`)

## Method

- Static search for TODO/FIXME/stubs/UnimplementedError  
- Lifecycle/dispose review (timers, sockets, painters, listeners)  
- LAN race / match lifecycle review  
- Game loop / rebuild / pool review  
- Fixes applied for confirmed high-severity defects  
- `flutter analyze`, `flutter test`, release builds  

## Confirmed issues → fixes

| ID | Severity | Evidence | Fix |
|----|----------|----------|-----|
| A1 | Critical | Guest stayed in gameplay when host sent `lobby` / closed room | `GameplayScreen` + `_LanResultsHost` listen to `RoomSession`; navigate via `lan_guest_bridge.dart` |
| A2 | Critical | Guest rematch only worked from lobby | `_LanResultsHost` starts match when `room.match` id changes |
| A3 | High | Guest snapshot drop leaked `Shot`/`Lob` | Recycle removed IDs in `GuestSync.apply`; guest `frame` recycles expired shots |
| A4 | High | `joinRoom` continued after leaving Join UI | `cancelJoin()` + generation token; Join `dispose` cancels |
| A5 | Medium | Mid-match `hello` mutated roster then kicked | Reject before mutating players |
| A6 | Medium | `leaveRoom` left `_gameHandlers` / seq maps | Cleared on leave |
| A7 | Medium | `applySettings` in `build` | Settings store listener |
| A8 | Medium | Banner `TextPainter` churn | Cached + disposed on game dispose; floaters dispose after paint |
| A9 | Medium | `GuestSync.silence()` unused | >6s silence → `onLanLost` |
| A10 | Medium | `renderScale` unused | Applied to `arenaCam.zoom` |

## Intentionally open (not silent defects)

| Item | Status |
|------|--------|
| Synthesized SFX/music | **Blocked** — `flame_audio` / VS C++20; stubs documented |
| `splatik://` cold-start deep link routing | **Partial** — manifest present; no `app_links` handler yet (QR/code/IP join work) |
| Global sprite atlas lifetime | **By design** — warm across rematches |
| Device LAN/FPS soak | **Manual** — outside this audit host |

## Validation

| Check | Result |
|-------|--------|
| `flutter analyze` | PASS (0) |
| `flutter test` | PASS (80/80) |
| Release builds | **PASS** — Windows exe + Android APK |
