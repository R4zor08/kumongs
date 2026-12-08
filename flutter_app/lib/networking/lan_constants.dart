/// Offline LAN play constants mirroring `src/shared/splatik/net.ts` and `netsync.ts`.
library;

const int maxLanPlayers = 4;

const String lanCodeChars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

const int lanUdpPort = 28765;

/// Host TCP listen port (preferred). Bind falls back to ephemeral if busy.
const int lanTcpBase = 28766;

const int snapHz = 30;

/// Soft position error (px) before guest starts lerping toward host.
const double lanSoftCorrectPx = 10;

/// Hard snap (px) for local prediction — above this, teleport (rubber-band floor).
const double lanHardSnapLocalPx = 160;

/// Hard snap (px) for remote fighters on apply.
const double lanHardSnapRemotePx = 180;

const int joinTimeoutMs = 12000;

const String lanBeaconMagic = 'SPLATIK1';

const int lanPingIntervalMs = 2000;
