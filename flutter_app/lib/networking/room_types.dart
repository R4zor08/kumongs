import '../data/ids.dart';

/// Wire-facing room types matching `src/shared/splatik/net.ts`.
enum NetRole { host, guest }

enum NetStatus { idle, opening, open, connecting, connected, error, closed }

class RoomPlayer {
  const RoomPlayer({
    required this.peer,
    required this.name,
    required this.charId,
  });

  final String peer;
  final String name;
  final CharId charId;
}

class RoomRules {
  const RoomRules({
    required this.mapId,
    required this.mode,
    required this.difficulty,
    required this.botsFill,
  });

  static const defaults = RoomRules(
    mapId: MapId.seasideMarket,
    mode: ModeId.tagRush,
    difficulty: Difficulty.standard,
    botsFill: true,
  );

  final MapId mapId;
  final ModeId mode;
  final Difficulty difficulty;
  final bool botsFill;

  RoomRules copyWith({
    MapId? mapId,
    ModeId? mode,
    Difficulty? difficulty,
    bool? botsFill,
  }) => RoomRules(
    mapId: mapId ?? this.mapId,
    mode: mode ?? this.mode,
    difficulty: difficulty ?? this.difficulty,
    botsFill: botsFill ?? this.botsFill,
  );
}

class MatchStart {
  const MatchStart({
    required this.id,
    required this.roster,
    required this.mapId,
    required this.mode,
    required this.difficulty,
    required this.botsFill,
  });

  final int id;
  final List<RoomPlayer> roster;
  final MapId mapId;
  final ModeId mode;
  final Difficulty difficulty;
  final bool botsFill;
}
