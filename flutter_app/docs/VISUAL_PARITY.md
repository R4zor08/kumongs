# Phase 12 — Cross-Platform Visual & Functional Parity

**Source of truth:** React/TypeScript web game in `src/` (Magic Patterns frames + `shared/splatik`).  
**Flutter targets:** Windows (desktop chrome ≈ web) and Android (landscape fullscreen + touch controls).  
**Design canvas:** 1280×720 logical; arena sim 1600×1000.

This document records intentional platform adaptations and Phase 12 verification. No redesign was performed — gaps were corrected toward the web reference.

---

## Screen matrix (11 original)

| # | Screen | Web frame | Flutter | Visual notes |
|--:|--------|-----------|---------|--------------|
| 1 | Main menu | `vrFyfa…` | `main_menu_screen.dart` | Menu BG + multi-stop ink gradient; logo float honors reduced motion |
| 2 | Choose how to play | `pPJz9…` | `choose_how_to_play_screen.dart` | Same tiles / tones |
| 3 | Match setup | `u5AAR…` | `match_setup_screen.dart` | Modes, bots, Cup toggle |
| 4 | Character select | `v6xEix…` | `character_select_screen.dart` | Art BG + blur; HD `SpritePreview` loop |
| 5 | Map select | `gLBBZH…` | `map_select_screen.dart` | 10 maps, frame colors |
| 6 | Lobby (host) | `x18Lzb…` | `lobby_screen.dart` | Room code / QR / roster |
| 7 | Join room | `i5t7uJ…` | `join_room_screen.dart` | Tiki art + blue gradient + blur |
| 8 | Gameplay | `gRU3ro…` | `gameplay_screen.dart` + Flame | SPLAT! banner, map postcard, knockdown copy, twin-stick HUD |
| 9 | Results | `s5rF3w…` | `results_screen.dart` | Winner gradient tint; win SFX gate |
| 10 | Cup | `oBCpPZ…` | `cup_screen.dart` | Best-of-3 progression |
| 11 | Settings | `qHJgEp…` | `settings_screen.dart` | Graphics / audio / controls / a11y |

Debug-only: `/system`, `/design` (not part of the original 11).

---

## Content inventory

| Asset / feature | Count | Parity |
|-----------------|------:|--------|
| Characters | 4 | HD sheets + animated preview |
| Maps | 10 | Art + arena floors + frame colors |
| Game modes | 4 | Tag Rush, Last Splash, Duo Dash, One Pop |
| Bot difficulties | 3 | Chill, Standard, Challenge |
| Cup | best-of-3 | Shared session rules |

Gameplay rules are shared via the Dart engine port of the web sim (modes, tags, HP, roll/lob CDs, paint, hazards). Automated coverage: `test/game/modes_bots_cup_test.dart`, `test/release/parity_checklist_test.dart`.

---

## Intentional platform-specific differences

Documented adaptations only — not visual redesigns.

| Area | Windows | Android | Web |
|------|---------|---------|-----|
| Orientation | Free / windowed; default ~1280×720 | Landscape fullscreen preferred | Browser viewport |
| Move / aim | Keyboard + mouse (web-equivalent) | Twin-stick virtual pads + action buttons | Keyboard + mouse / optional touch |
| Control chrome | Key hints (SPACE / Q) when not touch | On-screen joysticks; sizes from settings | Key hints / optional touch |
| Safe area | Title-bar / window chrome | Notch / inset via `SafeArea` | None |
| Audio | SFX/music **stubs** (`flame_audio` blocked on this toolchain) | Same stubs | WebAudio synthesizer |
| LAN deep links | Manual IP / code | Same + QR; cold-start package caveat | N/A (LAN native only in Flutter) |
| Particles / logo float | Honors **Reduced motion** | Same | Same (`prefersReducedMotion`) |
| Image blur on select/join | Approximate sigma (4 / 8) for CSS `blur-sm` / `blur-md` | Same | CSS filter on `<img>` |

Windows retains the desktop web interface layout (pointer HUD, no forced touch layer). Android keeps the same brand colors, fonts (Lilita One / body), icons, characters, maps, and arena rendering in landscape, with touch controls as the only control-surface adaptation.

---

## Phase 12 fixes applied

1. **Countdown go banner** — canvas text `GO!` → **`SPLAT!`** (web Announce).
2. **Gameplay HUD chrome** — map postcard during countdown; **SPLATTED!** / respawn / spectate copy while down.
3. **Character `SpritePreview`** — HD atlas loop matching `SpritePreview.tsx` (idle→run→aim→spray→roll→lob→victory).
4. **`TropicalBackground`** — optional gradient overlays + image blur for menu / join / character / results.
5. **Logo** — float + entrance scale skipped when reduced motion is on.
6. **Results** — winner-angle gradient tint; `audio.win()` when local player won (stub-gated like other SFX).

---

## Validation

| Check | Result |
|-------|--------|
| Static inventory (11 / 4 / 10 / 4 / 3) | Automated in `parity_checklist_test.dart` |
| Mode / bot / Cup rules | Automated game tests |
| `flutter analyze` | **PASS** (0 issues) |
| `flutter test` | **PASS** (81/81) |
| Side-by-side pixel screenshots (web / Windows / Android) | **Partial** — archive below; Android + full 11×3 matrix still manual |
| Pixel-diff CI golden suite | Not required for exit; intentional diffs above cover accepted variance |

### Screenshot archive (`docs/screenshots/phase12/`)

| File | Platform | State |
|------|----------|-------|
| `web_main_menu.png` | Web (Vite) | Main menu |
| `web_main_menu_1280x720.png` | Web | Main / hero composition |
| `web_character_select.png` | Web | Characters screen |
| `windows_main_menu.png` | Windows release | Main menu landscape (web-equivalent chrome) |
| `android_CAPTURE.txt` | Android | Device/emulator capture steps |

**Main-menu parity (web vs Windows):** Shared tropical menu art, SPLATIK logo + tagline, glossy PLAY, profile chip, round mute/settings/help, bottom Characters/Maps/Multiplayer/Cup. Windows wide layout shows hero card (web ≥768px). Remaining variance = window chrome / safe area / touch pads (documented).

### Screenshot capture protocol (remaining screens)

1. Lock logical size **1280×720** (Windows window; Android landscape; web browser).
2. For each of the 11 screens, navigate to the same session state (same char/map/mode).
3. Capture PNG named `{platform}_{screen}.png` into `docs/screenshots/phase12/`.
4. Compare layout tokens: brand gold headlines, ink strokes, cream body, map frame colors, HUD placement — not subpixel AA.

---

## Exit criteria

Original features and visual identity match the web reference except the **documented** adaptations above. Remaining open items carried from prior phases: real audio synthesis, physical-device LAN/FPS soaks, deep-link cold start.
