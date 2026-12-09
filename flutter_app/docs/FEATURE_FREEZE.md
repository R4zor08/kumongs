# SPLATIK v1.0.0 — Feature Freeze (Phase 20)

**Freeze date:** 2026-12-08  
**Version:** `1.0.0+20`  
**Channel:** `release`  
**Branch:** `release/1.0.0`

## Frozen feature set

No new gameplay features, modes, characters, maps, or network protocols for v1.0.0. Bug fixes, performance fixes, cert evidence, and Phase 26 maintenance tooling only. Experimental work must stay off the stable channel ([EXPERIMENTAL.md](EXPERIMENTAL.md)).

| Area | Frozen contents |
|------|-----------------|
| Characters | Mango, Ube, Calamansi, Guyabano |
| Maps | All 10 arenas |
| Modes | Tag Rush, One Pop, Last Splash, Duo Dash |
| Bots | Easy / Normal / Hard / Insane |
| Cup | Tournament progression |
| Controls | Twin-stick touch + keyboard/mouse; Windows F11 |
| Paint / health | Unlimited paint; KO heal `0.5` |
| Multiplayer | Offline LAN host/join (code / QR / IP) |
| Settings | Audio, graphics, accessibility, nickname |
| Platforms | Android (landscape) + Windows x64 |

## Explicit non-goals for this freeze

- New platforms (iOS, web Flutter, console)
- Architecture rewrites of `engine/` or `networking/`

## Approved maintenance enhancements (post-freeze)

- Bot tiers: Easy / Normal / Hard / Insane (replaces Chill / Standard / Challenge; legacy LAN wire accepted)
- Bundled local WAV audio via `audioplayers` (web-synth parity clips)

## Parity note

Feature freeze ≠ production certification. Phase 19 status remains **NOT READY** until device/human/audio blockers close — see [CERTIFICATION.md](CERTIFICATION.md).
