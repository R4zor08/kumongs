# Easy/Normal/Hard/Insane + local audio (build 27)

**Date:** 2026-12-09  
**Build:** `1.0.0+27`

## Difficulty (Flutter + web)

- Replaced Chill / Standard / Challenge with **Easy / Normal / Hard / Insane**.
- Skill params escalate (aimErr ↓, dodge/fire/speed ↑); Insane uses stronger shot lead and dodge reaction.
- LAN wire uses `easy|normal|hard|insane`; legacy `chill|standard|challenge` still decode.

## Audio

- Bundled WAVs under `assets/audio/` (generated from web synth recipes).
- `AudioService` uses `audioplayers` with an SFX pool + looping music; mute/master/music/sfx honored.
- Menu/setup/character/map/cup/lobby start music; match stops menu music and plays event SFX.

## Validation

| Check | Result |
|-------|--------|
| `flutter analyze` | **PASS** |
| `flutter test` | **PASS** (151/151 prior full run) |
| Signed release APK | **PASS** (`versionCode=27`, ~83.3 MB) |
| Physical device audio/FPS | **NOT RUN** (`adb` empty) |
| Production READY | Still gated by remaining Phase 19/22 items |

Do not declare store READY solely from this enhancement.
