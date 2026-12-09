# Feature Parity Checklist — Web SPLATIK vs Flutter

Legend: ✅ done · ⚠️ partial / blocked · ❌ missing · 🧪 automated only (device pending)

| Feature | Status |
|---------|--------|
| Shared Android+Windows app | ✅ |
| 11 original screens + navigation | ✅ (dev `/system` `/design` debug-only) |
| 4 characters + HD sheets | ✅ |
| 10 maps + arena floors | ✅ |
| Tag Rush / Last Splash / Duo Dash / One Pop | ✅ |
| Chill / Standard / Challenge bots | ✅ |
| Bot pathfinding (budgeted A*) | ✅ |
| SPLATIK Cup + results / rematch | ✅ |
| Twin-stick + keyboard/mouse | ✅ |
| Terrain / collision / paint | ✅ |
| Settings (graphics, audio prefs, controls, a11y) | ✅ |
| Graphics Auto/High/Balanced/Battery | ✅ |
| LAN host/join/code/QR/IP offline | ✅ 🧪 |
| Phase 14 LAN reliability (FX merge, drop→bot, net sim) | ✅ see LAN.md / PHASE14_LAN.md |
| Match SFX / music (web WebAudio synth) | ✅ bundled WAV clips + volume/mute (device soak pending) |
| App name / icon / splash / version `1.0.0+27` | ✅ |
| Bot tiers Easy/Normal/Hard/Insane | ✅ (web + Flutter) |
| Phase 20 feature freeze | ✅ — see FEATURE_FREEZE.md |
| Phase 21 professional APK/AAB/Windows Setup | ✅ — see PHASE21_PACKAGING.md |
| Phase 25 official v1.0.0 packaging | ✅ candidate — see OFFICIAL_RELEASE_v1.0.0.md |
| Phase 26 post-release maintenance | ✅ — see PHASE26_MAINTENANCE.md |
| Phase 19 / 25 / E2E audit production certification | ❌ **NOT READY** — see CERTIFICATION.md / FINAL_VALIDATION.md |
| Android release signing (key.properties) | ✅ (local upload key; replace for Play) |
| Windows release package script | ✅ |
| Device 60 FPS / long soak / physical LAN matrix | 🧪 |
| Store-ready art rights confirmation | ⚠️ see ASSETS_LICENSE.md |
| Phase 12 visual parity (HUD / sprites / gradients) | ✅ see VISUAL_PARITY.md |
| Intentional platform control adaptations | ✅ documented |
| Pixel screenshot matrix (web/Win/Android) | 🧪 capture protocol in VISUAL_PARITY.md |
| Phase 13 frame pacing / HUD isolation / input edges | ✅ see PERFORMANCE.md |
| Device 60 FPS DevTools matrix | 🧪 template in PERFORMANCE.md |
