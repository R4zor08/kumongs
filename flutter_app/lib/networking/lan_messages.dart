/// JSON wire codec for LAN room messages (`net.ts`) and game payloads (`netsync.ts`).
library;

import 'dart:convert';

import '../data/ids.dart';
import '../data/models.dart' show TeamScore;
import '../game/engine/types.dart';
import 'netsync.dart' show InputMsg, Snapshot;
import 'room_types.dart';

typedef JsonMap = Map<String, dynamic>;

String encodeLine(JsonMap msg) => '${jsonEncode(msg)}\n';

/// Parses one newline-delimited JSON object; returns null if malformed.
JsonMap? tryDecodeLine(String line) {
  final trimmed = line.trim();
  if (trimmed.isEmpty) return null;
  try {
    final raw = jsonDecode(trimmed);
    if (raw is! Map) return null;
    final m = Map<String, dynamic>.from(raw);
    final t = m['t'];
    if (t is! String) return null;
    return m;
  } catch (_) {
    return null;
  }
}

CharId _charFromWire(String? s) {
  if (s == null) return CharId.mango;
  return CharId.values.firstWhere(
    (c) => c.name == s,
    orElse: () => CharId.mango,
  );
}

String _charToWire(CharId id) => id.name;

RoomPlayer roomPlayerFromJson(JsonMap m) => RoomPlayer(
  peer: (m['peer'] as String?) ?? '',
  name: (m['name'] as String?) ?? 'Splatter',
  charId: _charFromWire(m['charId'] as String?),
);

JsonMap roomPlayerToJson(RoomPlayer p) => {
  'peer': p.peer,
  'name': p.name,
  'charId': _charToWire(p.charId),
};

RoomRules roomRulesFromJson(JsonMap m) => RoomRules(
  mapId: MapId.fromWire((m['mapId'] as String?) ?? ''),
  mode: ModeId.fromWire((m['mode'] as String?) ?? ''),
  difficulty: Difficulty.values.firstWhere(
    (d) => d.name == m['difficulty'],
    orElse: () => Difficulty.standard,
  ),
  botsFill: m['botsFill'] == true,
);

JsonMap roomRulesToJson(RoomRules r) => {
  'mapId': r.mapId.wire,
  'mode': r.mode.wire,
  'difficulty': r.difficulty.name,
  'botsFill': r.botsFill,
};

MatchStart matchStartFromJson(JsonMap m) => MatchStart(
  id: (m['id'] as num?)?.toInt() ?? 0,
  roster: (m['roster'] as List<dynamic>? ?? const [])
      .whereType<Map>()
      .map((e) => roomPlayerFromJson(Map<String, dynamic>.from(e)))
      .toList(),
  mapId: MapId.fromWire((m['mapId'] as String?) ?? ''),
  mode: ModeId.fromWire((m['mode'] as String?) ?? ''),
  difficulty: Difficulty.values.firstWhere(
    (d) => d.name == m['difficulty'],
    orElse: () => Difficulty.standard,
  ),
  botsFill: m['botsFill'] == true,
);

JsonMap matchStartToJson(MatchStart m) => {
  'id': m.id,
  'roster': m.roster.map(roomPlayerToJson).toList(),
  ...roomRulesToJson(
    RoomRules(
      mapId: m.mapId,
      mode: m.mode,
      difficulty: m.difficulty,
      botsFill: m.botsFill,
    ),
  ),
};

JsonMap helloMsg({required String name, required CharId charId}) => {
  't': 'hello',
  'name': name,
  'charId': _charToWire(charId),
};

JsonMap pickMsg(CharId charId) => {'t': 'pick', 'charId': _charToWire(charId)};

JsonMap roomMsg({
  required List<RoomPlayer> players,
  required RoomRules rules,
}) => {
  't': 'room',
  'players': players.map(roomPlayerToJson).toList(),
  'rules': roomRulesToJson(rules),
};

JsonMap startMsg(MatchStart match) => {
  't': 'start',
  'match': matchStartToJson(match),
};

JsonMap lobbyMsg() => {'t': 'lobby'};

JsonMap kickMsg(String reason) => {'t': 'kick', 'reason': reason};

JsonMap pingMsg(double at) => {'t': 'ping', 'at': at};

JsonMap pongMsg(double at) => {'t': 'pong', 'at': at};

JsonMap gameMsg(Object? payload, {int? seq}) {
  final m = <String, dynamic>{'t': 'game', 'd': gamePayloadToJson(payload)};
  if (seq != null) m['seq'] = seq;
  return m;
}

Object? gamePayloadToJson(Object? payload) {
  if (payload is Snapshot) return snapshotToJson(payload);
  if (payload is InputMsg) return inputMsgToJson(payload);
  if (payload is Map) return payload;
  return payload;
}

Object? gamePayloadFromJson(Object? raw) {
  if (raw is! Map) return raw;
  final m = Map<String, dynamic>.from(raw);
  final k = m['k'];
  if (k == 's') return snapshotFromJson(m);
  if (k == 'i') return inputMsgFromJson(m);
  return m;
}

/* ───────────── netsync wire ───────────── */

JsonMap snapshotToJson(Snapshot s) => {
  'k': 's',
  't': s.t,
  'ph': s.ph.name,
  'ov': s.ov,
  'ts': {'sun': s.ts.sun, 'surf': s.ts.surf},
  'w': s.w == null
      ? null
      : {'ids': s.w!.ids.map((id) => id.name).toList(), 'label': s.w!.label},
  'f': s.f,
  'sh': s.sh,
  'lb': s.lb,
  'fx': _outboxToJson(s.fx),
};

Snapshot snapshotFromJson(JsonMap m) {
  WinnerInfo? winner;
  final w = m['w'];
  if (w is Map) {
    final ids = (w['ids'] as List<dynamic>? ?? const [])
        .map((e) => _charFromWire(e as String?))
        .toList();
    winner = WinnerInfo(ids: ids, label: (w['label'] as String?) ?? '');
  }
  final ts = m['ts'];
  final team = ts is Map
      ? TeamScore(
          sun: (ts['sun'] as num?)?.round() ?? 0,
          surf: (ts['surf'] as num?)?.round() ?? 0,
        )
      : const TeamScore(sun: 0, surf: 0);
  return Snapshot(
    t: (m['t'] as num?)?.toDouble() ?? 0,
    ph: Phase.values.firstWhere(
      (p) => p.name == m['ph'],
      orElse: () => Phase.countdown,
    ),
    ov: (m['ov'] as num?)?.toDouble() ?? 0,
    ts: team,
    w: winner,
    f: _fighterRows(m['f']),
    sh: _shotRows(m['sh']),
    lb: _lobRows(m['lb']),
    fx: _outboxFromJson(m['fx']),
  );
}

List<List<dynamic>> _fighterRows(Object? raw) {
  if (raw is! List) return [];
  return raw
      .map((e) {
        if (e is! List || e.length < 2) return <dynamic>[];
        return [
          (e[0] as List).map((n) => (n as num).toDouble()).toList(),
          (e[1] as num).toInt(),
        ];
      })
      .where((row) => row.isNotEmpty)
      .toList();
}

List<List<double>> _shotRows(Object? raw) {
  if (raw is! List) return [];
  return raw
      .map((e) {
        if (e is! List) return <double>[];
        return e.map((n) => (n as num).toDouble()).toList();
      })
      .where((row) => row.isNotEmpty)
      .toList();
}

List<List<double>> _lobRows(Object? raw) {
  if (raw is! List) return [];
  return raw
      .map((e) {
        if (e is! List) return <double>[];
        return e.map((n) => (n as num).toDouble()).toList();
      })
      .where((row) => row.isNotEmpty)
      .toList();
}

JsonMap inputMsgToJson(InputMsg m) => {
  'k': 'i',
  'mx': m.mx,
  'my': m.my,
  'aim': m.aim,
  'ad': m.ad,
  'fire': m.fire,
  'refill': m.refill,
  'roll': m.roll,
  'lob': m.lob,
};

InputMsg inputMsgFromJson(JsonMap m) => InputMsg(
  mx: (m['mx'] as num?)?.toDouble() ?? 0,
  my: (m['my'] as num?)?.toDouble() ?? 0,
  aim: m['aim'] == null ? null : (m['aim'] as num).toDouble(),
  ad: m['ad'] == null ? null : (m['ad'] as num).toDouble(),
  fire: m['fire'] == true,
  refill: m['refill'] == true,
  roll: (m['roll'] as num?)?.toInt() ?? 0,
  lob: (m['lob'] as num?)?.toInt() ?? 0,
);

JsonMap _outboxToJson(Outbox fx) => {
  'splats': fx.splats
      .map(
        (s) => {'x': s.x, 'y': s.y, 'r': s.r, 'color': s.color, 'seed': s.seed},
      )
      .toList(),
  'bursts': fx.bursts
      .map(
        (b) => {
          'x': b.x,
          'y': b.y,
          'color': b.color,
          'n': b.n,
          'speed': b.speed,
        },
      )
      .toList(),
  'floaters': fx.floaters
      .map(
        (f) => {
          'x': f.x,
          'y': f.y,
          'text': f.text,
          'color': f.color,
          'life': f.life,
        },
      )
      .toList(),
  'events': fx.events
      .map((e) => {'id': e.id?.name, 'e': e.e.name, 'victim': e.victim?.name})
      .toList(),
};

Outbox _outboxFromJson(Object? raw) {
  final box = Outbox();
  if (raw is! Map) return box;
  final splats = raw['splats'];
  if (splats is List) {
    for (final s in splats) {
      if (s is! Map) continue;
      box.splats.add(
        PaintSplat()
          ..x = (s['x'] as num?)?.toDouble() ?? 0
          ..y = (s['y'] as num?)?.toDouble() ?? 0
          ..r = (s['r'] as num?)?.toDouble() ?? 0
          ..color = (s['color'] as String?) ?? ''
          ..seed = (s['seed'] as num?)?.toDouble() ?? 0,
      );
    }
  }
  final bursts = raw['bursts'];
  if (bursts is List) {
    for (final b in bursts) {
      if (b is! Map) continue;
      box.bursts.add(
        Burst(
          x: (b['x'] as num?)?.toDouble() ?? 0,
          y: (b['y'] as num?)?.toDouble() ?? 0,
          color: (b['color'] as String?) ?? '',
          n: (b['n'] as num?)?.toInt() ?? 0,
          speed: (b['speed'] as num?)?.toDouble() ?? 0,
        ),
      );
    }
  }
  final floaters = raw['floaters'];
  if (floaters is List) {
    for (final f in floaters) {
      if (f is! Map) continue;
      box.floaters.add(
        Floater()
          ..x = (f['x'] as num?)?.toDouble() ?? 0
          ..y = (f['y'] as num?)?.toDouble() ?? 0
          ..text = (f['text'] as String?) ?? ''
          ..color = (f['color'] as String?) ?? ''
          ..life = (f['life'] as num?)?.toDouble() ?? 0,
      );
    }
  }
  final events = raw['events'];
  if (events is List) {
    for (final e in events) {
      if (e is! Map) continue;
      box.events.add(
        NetEvent(
          id: e['id'] == null ? null : _charFromWire(e['id'] as String?),
          e: GameEvent.values.firstWhere(
            (ev) => ev.name == e['e'],
            orElse: () => GameEvent.shoot,
          ),
          victim: e['victim'] == null
              ? null
              : _charFromWire(e['victim'] as String?),
        ),
      );
    }
  }
  return box;
}
