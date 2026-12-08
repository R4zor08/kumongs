# Phase 17 — Device Compatibility & Application Lifecycle

## System requirements

### Android (supported)

| | Minimum | Recommended |
|--|---------|-------------|
| OS | Android **7.0** (API **24**) | Android 12+ |
| Display | Landscape, ≥ **960×540** logical | 16:9 / 20:9 phones & tablets |
| GPU | OpenGL ES 3.0 / Vulkan capable | Mid-range Adreno / Mali / PowerVR |
| RAM | **3 GB** | **4 GB+** |
| Network | Local Wi‑Fi for LAN | Same AP / hotspot for 2–4P |

**Unsupported / not targeted:** phones locked to portrait-only OEM skins that ignore `sensorLandscape`; API &lt; 24; foldables in dual-pane modes (untested).

### Windows (supported)

| | Minimum | Recommended |
|--|---------|-------------|
| OS | **Windows 10** 64-bit (1809+) | Windows 11 |
| CPU | Dual-core x64 | Quad-core |
| GPU | Integrated (DX11 / WDDM) | Discrete DX12 |
| RAM | **4 GB** | **8 GB+** |
| Display | 1280×720 @ 100% scaling | 1080p–1440p; 100–150% scaling |
| Window | Min **960×540**; F11 / Settings fullscreen | |

**Unsupported / not targeted:** Windows ARM without x64 emulation validation; Windows 7/8; multi-GPU exclusive fullscreen quirks (untested).

---

## Lifecycle behavior (implemented)

| Event | Solo | LAN host/guest |
|-------|------|----------------|
| Shade / Alt-Tab / minimize | Freeze sim; clear inputs | Keep sim/net alive; clear inputs; silence clock refreshed on resume |
| Resume | Immersive re-applied (Android); focus; audio resume | Same + `GuestSync.noteActivity` |
| Memory pressure | Terrain + label trim; graphics step-down | Same |
| Touch interrupt | Stick overlay remounts (`reset` token) | Same |
| Windows blur / resize / leave FS | Clear held mouse fire | Same |
| F11 / Settings | Toggle `window_manager` fullscreen | Same |

---

## Device compatibility matrix

Honesty: physical low/mid/high Android tiers, iGPU vs dGPU Windows, and refresh-rate matrices were **not** executed in this CI/host environment. Rows marked **NOT RUN** must be filled on real hardware before claiming exit criteria complete.

### Android

| Device class | Aspect / Hz | Fresh install | Startup | Gameplay | Settings | Audio stub | LAN | Lifecycle interrupts | Perf log | Status |
|--------------|-------------|---------------|---------|----------|----------|------------|-----|----------------------|----------|--------|
| Low-end (API 24–28, 3 GB) | 16:9 @ 60 | — | — | — | — | — | — | — | — | **NOT RUN** |
| Mid-range | 20:9 @ 90 | — | — | — | — | — | — | — | — | **NOT RUN** |
| High-end | 20:9 @ 120 | — | — | — | — | — | — | — | — | **NOT RUN** |
| Notch / punch-hole | any | — | — | cutout HUD pad | — | — | — | immersive resume | — | **NOT RUN** |
| Emulator / host analyze | n/a | n/a | code paths | unit | unit | unit | unit | unit | host CPU | **PASS** (automated) |

### Windows

| Config | Scaling | Fresh install | Startup | Gameplay | Fullscreen F11 | Resize / min / restore | Alt+Tab focus | KB/mouse after focus | Perf log | Status |
|--------|---------|---------------|---------|----------|----------------|------------------------|---------------|----------------------|----------|--------|
| Win10 iGPU | 100% | — | — | — | — | — | — | — | — | **NOT RUN** |
| Win10/11 dGPU | 125–150% | — | — | — | — | — | — | — | — | **NOT RUN** |
| Multi-monitor | mixed | — | — | — | — | — | — | — | — | **NOT RUN** |
| Host CI / analyze | n/a | n/a | code | unit | wired | WindowListener wired | wired | wired | host CPU | **PASS** (automated) |

### Interrupt checklist (manual)

- [ ] Notification shade mid-match — inputs clear; immersive returns
- [ ] Incoming call / lock screen — resume without stuck sticks
- [ ] App switch / recents — LAN peer does not false-drop within ~6s
- [ ] Windows minimize / Alt+Tab — no stuck WASD or mouse spray
- [ ] Low-memory kill risk — Auto/Battery step-down without crash

---

## Automated validation

```bash
cd flutter_app
flutter analyze
flutter test test/core/phase17_lifecycle_test.dart
flutter test
```

Record device FPS with the template in [PERFORMANCE.md](PERFORMANCE.md).

## Exit criteria status

| Criterion | Status |
|-----------|--------|
| Code: lifecycle, cutout HUD pad, immersive resume, Windows focus/FS, memory step-down | **PASS** |
| Automated unit coverage | **PASS** |
| All supported physical configs meet documented FPS / function | **NOT RUN** — matrix above |
| Unsupported configs identified | **Documented** in this file |
