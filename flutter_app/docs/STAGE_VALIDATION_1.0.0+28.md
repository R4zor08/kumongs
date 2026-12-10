# Staged validation — SPLATIK 1.0.0+28

Host date: 2026-12-10. Channel: `release`. Build: `1.0.0+28`.

## Stage 1 — UI / design vs web + screenshots — PASS (host)

Lobby (`canStart`, QR gate, guest gold code, ping chip, dashed slots), match setup grids + StrokeInkText, character check badge, settings fav check overlay, main menu nav gaps + help 2-col.

Device screenshot vs attached references: **NOT RUN** (no adb device).

## Stage 2 — Landscape fullscreen — PASS (host code)

Android `sensorLandscape` + immersive sticky + app-wide resume; theme fullscreen + API28 cutout; `DesignScale` safe content box; Windows window_manager F11.

Physical Android landscape soak: **NOT RUN**.

## Stage 3 — Functionality — PASS (host tests)

Regression suites green (see Stage 7). Solo/Cup/LAN on device: **NOT RUN**.

## Stage 4 — AI Easy/Normal/Hard/Insane — PASS

Four wire ids + legacy decode; `skillByDifficulty` + bots lead/dodge confirmed by `difficulty_tiers_test` / `modes_bots_cup_test`.

## Stage 5 — BGM / SFX — PASS (host code)

13 WAVs; `ScreenMusic` on menus including settings/join/results; match SFX + countdown; bootstrap unlock (skipped under Test binding); lifecycle pause/resume.

Device audible check: **NOT RUN**.

## Stage 6 — Performance — PASS (host)

Existing cull/particle/auto-graphics retained; audio warm-up non-blocking. Device 60 FPS claim: **NOT RUN**.

## Stage 7 — Analyze / tests / devices

| Check | Result |
|---|---|
| `flutter analyze --no-pub lib test` | **PASS** (0 issues) |
| Folder tests: assets, core, data, game (prior run), navigation, networking, release, settings, ui, widget_test | **PASS** |
| `adb devices` | empty → physical matrix **NOT RUN** |

## Stage 8 — Release builds

| Artifact | Result |
|---|---|
| Android APK `dist/SPLATIK-android-1.0.0.apk` | **PASS** (~83.4 MB, versionCode 28) |
| Windows zip `dist/SPLATIK-windows-x64-1.0.0.zip` | **PASS** (~42.1 MB) after vendored WIL pin for VS2019 |
| Archive | `releases/archive/1.0.0+28/` |

Windows note: upstream `audioplayers_windows` 4.4.1 needs VS2022; overridden with `third_party/audioplayers_windows` + WIL `1.0.220914.1`.

## Verdict

Host staged work for **1.0.0+28** is complete with packaging. Production device acceptance remains **NOT RUN** (no adb). Do not treat physical-device certification as closed.
