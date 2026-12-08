# SPLATIK offline LAN multiplayer

SPLATIK LAN play keeps all game traffic on your local network. Devices only need a shared Wi‑Fi or phone hotspot so UDP discovery can find the host.

## Ports

- **UDP 28765** — room discovery beacons (stale hits pruned after 5s)
- **TCP 28766** — preferred host listen port (falls back to ephemeral if busy)

QR / join links should include `ip` + `port` when discovery is blocked. Code-only joins use UDP discovery and **do not** assume port 28766.

### Windows Firewall

Allow inbound and outbound for **TCP and UDP 28765–28766** for the Flutter/desktop runner or your packaged `splatik.exe`.

PowerShell (run as Administrator), adjust the program path as needed:

```powershell
New-NetFirewallRule -DisplayName "Splatik LAN UDP" -Direction Inbound -Protocol UDP -LocalPort 28765-28766 -Action Allow
New-NetFirewallRule -DisplayName "Splatik LAN TCP" -Direction Inbound -Protocol TCP -LocalPort 28765-28766 -Action Allow
```

## Connecting players

1. Put every device on the **same Wi‑Fi**, or have guests join the **host phone’s hotspot**.
2. Host: **With friends → Host a room → Create room → To lobby**. Share the **5-letter code** or **QR** (`splatik://join?...`).
3. Guests: **Join a room** — enter the code, scan/paste the QR link, or type **`host-ip:port`** if discovery is blocked.

## Troubleshooting

- **Code not found** — same subnet/hotspot; disable VPN; allow multicast on Wi‑Fi.
- **Timed out to IP** — confirm the host firewall allows TCP; try the port shown in the QR (`port=` query).
- **Guest can join but match desyncs** — stay on the same LAN; avoid switching networks mid-match.

## Offline LAN

No internet is required after discovery. A mobile hotspot **with** cellular data still works because devices only talk to each other once the guest knows the host address.

---

## Phase 14 — reliability notes

### Sync model (unchanged rules)

- Host-authoritative: host runs `step()`, guests send inputs (~40 Hz) and receive snapshots (30 Hz).
- Guest prediction + soft position reconcile; hard snap only beyond ~160 px local / ~180 px remote.
- Paint/FX are delta channels: coalesced or reordered snaps **merge FX** so paint is not lost.
- Outbound TCP queue (48): snapshots/inputs are latest-wins; room/start/kick stay reliable.

### Disconnect

- Guest drop on host → `RemoteInputs.drop` + fighter `ctrl` becomes **bot** (no stuck fire).
- Guest host-loss still uses silence / closed status → lobby (existing bridge).

### Automated results (agent host, 2026-12-08)

Run: `flutter test test/networking/lan_reliability_test.dart --reporter expanded`

| Scenario | Result |
|----------|--------|
| Latency 20 ms / 0% loss (200 msgs) | delivered 200 / dropped 0 |
| 50 ms / 1% + 5 ms jitter | 196 / 4 |
| 100 ms / 3% + 15 ms jitter | 193 / 7 |
| 200 ms / 5% + 40 ms jitter | 191 / 9 |
| Lossy snapshot pipeline (5% loss) | 59/60 delivered; FX merge applied 118 splat deltas |
| Loopback 2P host→guest startMatch | PASS |
| FX merge + stale apply + RemoteInputs.drop | PASS |

### Device matrix (manual)

Android↔Android, Windows↔Windows, Android↔Windows, 2–4 players, hotspot, and extended 4P soaks remain **on-device**. Use profile/release builds; record host/guest FPS independently in DevTools.