# Asset & font attribution

## Game art

Character portraits, map art, arenas, sprite sheets, and menu background were downloaded from the original SPLATIK Magic Patterns / CDN URLs documented in `assets/manifest/download_log.json` and `docs/ASSET_INVENTORY.md`.

**Distribution note:** Confirm you hold redistribution rights for Magic Patterns / generated art before public store submission. This repository treats them as authorized for the local SPLATIK migration project.

## Fonts

| Family | Files | License |
|--------|-------|---------|
| Lilita One | `assets/fonts/LilitaOne-Regular.ttf` | SIL Open Font License 1.1 (Google Fonts) |
| Nunito | Bold / ExtraBold / Black under `assets/fonts/` | SIL Open Font License 1.1 (Google Fonts) |

OFL text: https://scripts.sil.org/OFL

## Branding icon

`assets/branding/app_icon.png` is a simple brand mark (ink + gold splat) generated for launcher/splash use — not from the CDN set.

## Audio

The original web game uses **synthesized** Web Audio (no audio files). Flutter currently stubs the same call sites; no third-party audio samples are bundled.
