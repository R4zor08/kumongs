# Screenshot UI parity — SPLATIK 1.0.0+29

## Host results

| Check | Result |
|---|---|
| Main menu breakpoints + logo/tagline/hero/nav | **PASS** (code vs web) |
| MenuTile single-line labels + scale floor | **PASS** |
| Character select 3-col short (64 / 0.8 / 1.2) + cream check | **PASS** |
| Maps / match setup landscape two-pane | **PASS** |
| Settings short horizontal tabs + graphics AUTO label | **PASS** |
| Touch controls + Controls settings (existing) | **PASS** (unchanged, verified present) |
| `flutter analyze` edited files | **PASS** (0 issues) |
| Widget + navigation + UI tests | **PASS** (11) |
| Android release APK | **PASS** → `dist/SPLATIK-android-1.0.0.apk` |
| Windows release zip | **PASS** → `dist/SPLATIK-windows-x64-1.0.0.zip` |

## NOT RUN

- On-device screenshot compare vs attached web images (no adb)
- Physical LAN / 60 FPS soak / DevTools profile on device
- Full folder regression suite (targeted UI suite only this pass)
