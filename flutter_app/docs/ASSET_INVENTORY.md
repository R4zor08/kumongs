# SPLATIK Asset Inventory (Phase 2)

Source of truth: React/TS CDN URLs in `src/shared/splatik/data.ts`, `sheets.ts`, and menu frames.  
Bundled under `flutter_app/assets/`. Audio remains synthesized (no files) — see `audio.ts`.

## Summary

| Category | Count | Local path | Status |
|----------|------:|------------|--------|
| Menu background | 1 | `assets/images/ui/menu_bg.jpg` | Bundled |
| Character portraits | 4 | `assets/images/characters/*_art.jpg` | Bundled |
| Map preview art | 10 | `assets/images/maps/*_art.jpg` | Bundled |
| Map arena floors | 10 | `assets/images/maps/*_arena.jpg` | Bundled |
| Sprite sheets (front/back/extra) | 12 | `assets/images/sheets/*` | Bundled |
| Fonts (Lilita One + Nunito 700/800/900) | 4 | `assets/fonts/` | Bundled |
| Raster icons | 0 | Drawn in Flutter (`lib/ui/icons.dart`) | N/A |
| Audio files | 0 | Web Audio oscillators → Phase 6 | N/A (by design) |
| **Total required images** | **37** | | **37/37** |

Download log: `assets/manifest/download_log.json`.

## CDN → local mapping

### UI
| Key | Original URL id | Local |
|-----|-----------------|-------|
| MENU_BG | `a58e943b-5a0f-4c79-93a9-2f4dab6762f5` | `images/ui/menu_bg.jpg` |

### Characters
| Id | Portrait UUID | Local |
|----|---------------|-------|
| mango | `c5102850-…` | `characters/mango_art.jpg` |
| tiki | `a1f99d2d-…` | `characters/tiki_art.jpg` |
| miso | `42de8924-…` | `characters/miso_art.jpg` |
| ube | `8fd81cba-…` | `characters/ube_art.jpg` |

### Maps (art + arena)
Each map id (`seaside-market` … `water-park`) has `*_art.jpg` and `*_arena.jpg` under `images/maps/`.

### Sprite sheets
| Char | Front | Back | Extra (lob/refill) |
|------|-------|------|--------------------|
| mango | `mango_front.png` scale 1 | `mango_back.jpg` 0.686 | `mango_extra.png` 1.347 |
| tiki | `tiki_front.png` 1 | `tiki_back.jpg` 0.643 | `tiki_extra.png` 1.228 |
| miso | `miso_front.png` 1 | `miso_back.jpg` 0.725 | `miso_extra.png` 1.095 |
| ube | `ube_front.png` 1 | `ube_back.jpg` 0.518 | `ube_extra.png` 1.312 |

Frame coordinates: `lib/data/sheets.dart` (exact port of `sheets.ts`).

### Fonts
| Family | Files | Source |
|--------|-------|--------|
| LilitaOne | `LilitaOne-Regular.ttf` | Google Fonts (github.com/google/fonts) |
| Nunito | Bold / ExtraBold / Black | fonts.gstatic.com via Google Fonts CSS |

## Unavailable / deferred

| Item | Notes |
|------|-------|
| None for required images | All 37 CDN images downloaded successfully |
| Audio assets | Original has **no** audio files; synth only. Deferred to Phase 6 (`flame_audio` blocked on VS 2019) |

## Parity rules enforced

- Original resolution / transparency / aspect preserved (byte-identical downloads).
- Sprite `FrameRect` values unchanged from `sheets.ts`.
- No placeholder or substitute art silently introduced.
- Runtime loads use `AssetImage` / `Image.asset` only (offline).
