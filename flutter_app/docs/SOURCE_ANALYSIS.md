# SPLATIK Source Analysis (React / TypeScript → Flutter)

Source of truth: repository root `src/` (web prototype). Flutter target: `flutter_app/`.

## Screens (prototype navigation graph)

| Screen | Frame / module | Role |
|--------|----------------|------|
| Main menu | `vrFyfaY7w3dXdfSpUtLwh7.frame` | PLAY, Characters, Maps, Multiplayer, Cup, Settings, mute/help |
| Choose how to play | `oBCpPZqTAvg5aNxvQiJ6qn.frame` | Quick Start, Setup, Host, Join |
| Match setup | `u5AAR8gewULcHi14kTX15P.frame` | Competition, mode, difficulty, map/char shortcuts, start/host |
| Character select | `v6xEixRnbyGHAvzaqczZyZ.frame` | Pick Mango/Tiki/Miso/Ube |
| Map select | `gLBBZH6NcKunao4NcM6WBC.frame` | Pick among 10 arenas |
| Gameplay | `gRU3roHWgVfMrcrvkhRAxb.frame` | Canvas match + HUD + pause + touch controls |
| Results | `s5rF3wfuysqAed5SWYrAdb.frame` | Winner, rematch, lobby, menu, cup |
| Multiplayer lobby | `x18LzbrhjGRaH94ZY6FYQ7.frame` | Room code, QR, roster, bots fill, start |
| Join room | `i5t7uJCTg9JEsfdZXr8raK.frame` | Enter/scan code, auto-join from `?join=` |
| Splatik Cup | `pPJz9M5ySXrdYx7ADtbsqo.frame` | Best-of rounds tracker |
| Settings | `qHJgEpaKpYcC8mpJDMCB3S.frame` | Audio, graphics, controls, accessibility |

Orchestrator: `gw67ranxf2aJfyHwDHE44D.prototype/index.tsx` (viewport **1280×720**).

Shared UI primitives: `shared/splatik/ui.tsx` (logo, arcade buttons, panels, character frames, tropical backgrounds).

## Characters

| ID | Name | Species | Key stats (speed / range / fireRate / health) |
|----|------|---------|-----------------------------------------------|
| mango | MANGO | Golden Gecko | 310 / 470 / 0.26 / 100 |
| tiki | TIKI | Tropical Bird | 280 / 600 / 0.30 / 100 |
| miso | MISO | Floral Cat | 290 / 420 / 0.18 / 100 |
| ube | UBE | Hermit Crab | 255 / 480 / 0.28 / **125** |

Art + HD animation sheets hosted on Magic Patterns CDN (`data.ts`, `sheets.ts`).

## Maps (10)

Seaside Market, Barangay Plaza, Bamboo Forest, Volcanic Island, Midnight Fiesta, Pirate Harbor, Crystal Cavern, Rice Terrace Village, Coconut Beach Resort, Tropical Water Park.

Each map: preview art, arena floor art, landmarks, palette, floor pattern, edge kind, frame colors, obstacle rects (`data.ts`) + terrain hazards/bridges/spawns (`terrain.ts`).

## Game modes

| Mode | Rule | Target |
|------|------|--------|
| Tag Rush | First to N tags, respawns | 7 |
| Last Splash | Last standing | 0 (elimination) |
| Duo Dash | Sun vs Surf teams | 12 team tags |
| One Pop | Every hit tags | 7 |

Difficulties: Chill / Standard / Challenge (bot aim, think rate, fire, dodge, lob, speed multipliers in `engine.ts`).

## Settings (`settings.ts`)

Nickname, favorite character, graphics (`auto|high|balanced|battery`), show FPS, master/music/sfx volumes, muted, joystick/button size, control opacity, left-handed, reduced motion, readable text, high contrast, shape markers. Persisted via `localStorage` key `splatik.settings.v1`.

## Animations (`spriteAtlas.ts` / `sheets.ts`)

Sequences: idle, run, aim, spray, roll, lob, refill, hit, ko, respawn, victory, defeat (+ back:idle / back:run).  
Facing: 8-way with hysteresis; atlas cleaning via canvas `getImageData`.

## Game mechanics (`engine.ts`)

- Arena **1600×1000**, fighter radius 30
- Phases: countdown → play → over
- Move, aim, spray shots, lob arcs, roll i-frames, refill (input exists; unlimited paint note in header)
- Terrain foot collision (`moveFeet`), paint blocking
- Damage 25 shot / 34 lob; KO heal 50% max HP; shields on respawn
- Bots with pathing (`findPath`) and skill tables
- MatchResult rows for scoreboard

## Rendering (`render.ts`)

Offscreen floor + paint layers, arena image cover-fit, live water/lava, obstacles, fighters via atlas, aim line, shots/lobs/particles/floaters, camera follow + shake, DPR auto-scale.

## Multiplayer (`net.ts` + `netsync.ts`)

- PeerJS P2P; host code `splatik-lan-XXXXX` (5 chars)
- Host authoritative simulation @ 30 Hz snapshots; guests send inputs + predict local movement
- QR join URL `?join=CODE`
- Max 4 players; bots fill option
- Messages: hello, pick, room, start, lobby, kick, ping/pong, game

## Audio (`audio.ts`)

Web Audio API oscillators — no asset files. SFX + looping marimba pattern. Gated by settings volumes; requires user gesture unlock.

## Controls

- Desktop: WASD/arrows, mouse aim, click spray, Space roll, Q lob, Esc/P pause
- Touch: twin sticks (move + aim/spray), Lob/Roll buttons (`TouchControls.tsx`)

## Browser-dependent → Flutter replacements

| Web API / lib | Usage | Flutter replacement |
|---------------|-------|---------------------|
| Canvas 2D | Arena render | Flame `Canvas` / components |
| `requestAnimationFrame` | Game loop | Flame `update`/`render` |
| PeerJS / WebRTC | LAN rooms | Flutter WebRTC / custom P2P (Phase 7) |
| `localStorage` | Settings | `shared_preferences` |
| Web Audio API | SFX/music | `flame_audio` + synthesis/assets (Phase 6) |
| DOM Pointer events | Input | Flutter gestures / Flame input |
| `location` / QR | Join links | Deep links + `qr_flutter` |
| `matchMedia` | Coarse pointer / reduced motion | Platform + MediaQuery |
| Cross-origin image + `getImageData` | Atlas clean | Local/bundled images + Dart image processing |
| CSS / Tailwind / fonts | UI | Flutter widgets + theme (Phase 3) |
| `window` sizing | Desktop shell | `window_manager` + Windows runner |

## Shared UI components to port

Splat, SplatikLogo, ArcadeButton, RoundButton, GlossyPlayButton, CircleNavButton, Panel, TropicalBackground, ScreenHeader, Motif, CharacterFrame, HeroCard, ArenaPreview, Nameplate, Pips, icons set.
