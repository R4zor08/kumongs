# SPLATIK — Configuration & Signing Security

## Never commit

| Path | Contents |
|------|----------|
| `android/key.properties` | Store/key passwords, alias, keystore path |
| `android/keystore/*.jks` / `*.keystore` | Private signing keys |
| `android/local.properties` | Machine SDK paths |

These paths are listed in both `flutter_app/.gitignore` and the repo-root `.gitignore`.

## Local release signing

1. Copy `android/key.properties.example` → `android/key.properties`.
2. Fill passwords / alias; place the keystore under `android/keystore/` (gitignored).
3. Build with `flutter build apk --release` / `appbundle` / `scripts/package_release.ps1`.

The workspace may contain a **local-only** upload keystore for CI packaging. **Rotate** store/key passwords and replace the keystore before any Play Store or public distribution.

## Application config

- Runtime settings (nickname, audio, graphics) use `SharedPreferences` on-device — no secrets.
- LAN multiplayer is offline/local network only; do not embed cloud API keys in the app.
