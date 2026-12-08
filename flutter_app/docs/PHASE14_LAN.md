# Phase 14 — Advanced Cross-Platform LAN Reliability

## Goals

Improve host-authoritative sync, guest prediction, message ordering/backpressure, discovery/join, and disconnect cleanup **without** changing multiplayer UI or game rules.

## Changes

| Area | Change |
|------|--------|
| Paint/FX | `mergeSnapshotFx` on guest coalesce; stale snaps still apply FX |
| Transport | Snapshot/input latest-wins in 48-line TCP queue; prefer dropping non-reliable |
| Host bind | Prefer TCP **28766**; ephemeral fallback if busy |
| Join | Code-only deep links → discovery (port 0); bare IP still uses 28766 |
| Discovery | Beacon hits older than 5s pruned |
| Prediction | Soft correct also blends `vx`/`vy`; hard-snap thresholds tuned |
| Clock | Gradual guest clock pull when drift &lt; 0.6s |
| Disconnect | `onPeerDropped` → `RemoteInputs.drop` + remote→bot |
| Sim harness | `LanNetSim` latency/loss/jitter for tests |

## Tests

- `test/networking/lan_reliability_test.dart` — latency 20/50/100/200 ms, loss 0/1/3/5%, FX merge, loopback 2P, deep-link parse
- Existing `lan_protocol_test`, `room_session_test`, `lan_audit_test`

## Honest gaps

Physical Android/Windows cross-play, hotspot, and extended 4P sessions were **not** run in this agent environment. See measured sim results in `docs/LAN.md`.
