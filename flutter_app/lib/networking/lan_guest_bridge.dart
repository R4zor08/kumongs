/// Shared guest/host LAN session helpers (Phase 11 audit — single sync path).
library;

import '../state/splatik_session.dart';
import 'room_session.dart';
import 'room_types.dart';

void syncSessionFromMatch(
  SplatikSession session,
  RoomSession room,
  MatchStart match,
) {
  final me = room.players.cast<RoomPlayer?>().firstWhere(
    (p) => p!.peer == room.me,
    orElse: () => null,
  );
  if (me != null) {
    session.selectChar(me.charId);
  }
  session
    ..setMap(match.mapId)
    ..setMode(match.mode)
    ..setDifficulty(match.difficulty)
    ..setBotsFill(match.botsFill);
}

/// True when the guest should leave the match shell and return to lobby.
bool guestShouldReturnToLobby(RoomSession room) {
  if (room.role != NetRole.guest) return false;
  if (room.status == NetStatus.error || room.status == NetStatus.closed) {
    return true;
  }
  // Host sent `lobby` (match cleared) while guest was still in gameplay/results.
  return room.match == null &&
      room.lobbyAt > 0 &&
      room.status == NetStatus.open;
}

/// True when the guest lost the host connection entirely.
bool guestLostHost(RoomSession room) {
  if (room.role != NetRole.guest) return false;
  return room.status == NetStatus.idle ||
      room.status == NetStatus.closed ||
      room.status == NetStatus.error;
}
