# SPLATIK — Rollback-Ready Release Packages (Phase 26)

## Goal

Every published stable build must leave a **complete, immutable archive** so operators can reinstall the previous good build without rebuilding from memory.

## Archive layout

```
releases/archive/
  1.0.0+25/
    SPLATIK-android-1.0.0.apk
    SPLATIK-android-1.0.0.aab
    SPLATIK-windows-x64-1.0.0.zip
    SPLATIK-windows-x64-setup-1.0.0.exe
    MANIFEST.txt
  1.0.0+26/
    ...
```

Archives are **local / operator-managed** (gitignored binaries). Source trees remain in git tags / `backups/SPLATIK-*-source-*.zip`.

## Create an archive

After a successful `package_professional.ps1` (or equivalent):

```powershell
powershell -ExecutionPolicy Bypass -File flutter_app/scripts/archive_release.ps1
```

Optional: `-Version 1.0.0 -Build 26`

## Rollback procedure

1. Identify last known-good build from [CHANGELOG.md](CHANGELOG.md) / archive folder name.
2. Stop distributing the bad build.
3. Reinstall from `releases/archive/<version>+<build>/`:
   - Android: sideload archived APK (or upload archived AAB to internal track).
   - Windows: run archived Setup **or** extract archived ZIP.
4. Confirm `splatik.exe` / APK version matches the archive (`aapt dump badging` / FileVersion).
5. File a postmortem; do not delete the bad archive until root cause is closed.

## Rules

- Never mutate files inside an existing `releases/archive/<id>/` folder — write a new build id.
- Keep at least the **two most recent** stable archives online for operators.
- Signing keys stay out of git ([SECURITY.md](SECURITY.md)); archives are signed artifacts only.
