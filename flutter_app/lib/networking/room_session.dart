/// Offline LAN room session mirroring `net.ts` RoomState + actions.
library;

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../core/logging/diagnostic_journal.dart';
import '../data/characters.dart';
import '../data/ids.dart';
import 'lan_constants.dart';
import 'lan_discovery.dart';
import 'lan_messages.dart';
import 'lan_transport.dart';
import 'netsync.dart' show InputMsg, Snapshot;
import 'room_types.dart';

double _monoMs() => DateTime.now().microsecondsSinceEpoch / 1000;

String makeLanCode() {
  final r = math.Random();
  final buf = StringBuffer();
  for (var i = 0; i < 5; i++) {
    buf.write(lanCodeChars[r.nextInt(lanCodeChars.length)]);
  }
  return buf.toString();
}

String cleanPlayerName(String n) {
  final s = n.isEmpty ? 'Splatter' : n;
  return s.length <= 14 ? s : s.substring(0, 14);
}

CharId freeChar(List<RoomPlayer> players, CharId want, String selfPeer) {
  final taken = players
      .where((p) => p.peer != selfPeer)
      .map((p) => p.charId)
      .toSet();
  if (!taken.contains(want)) return want;
  for (final c in characters) {
    if (!taken.contains(c.id)) return c.id;
  }
  return want;
}

class HostEndpoint {
  const HostEndpoint({required this.ip, required this.port});

  final String ip;
  final int port;
}

/// Deep link / QR join payload.
String joinPayload({
  required String code,
  required String ip,
  required int port,
}) => 'splatik://join?code=$code&ip=$ip&port=$port';

Future<String?> pickLanIPv4() async {
  try {
    final interfaces = await NetworkInterface.list(
      type: InternetAddressType.IPv4,
      includeLinkLocal: false,
    );
    for (final iface in interfaces) {
      for (final addr in iface.addresses) {
        if (!addr.isLoopback && !addr.isLinkLocal) {
          return addr.address;
        }
      }
    }
  } catch (_) {}
  return InternetAddress.loopbackIPv4.address;
}

class RoomSession extends ChangeNotifier {
  RoomSession({this.udpPort = lanUdpPort, this.tcpBindPort = lanTcpBase});

  final int udpPort;

  /// Preferred TCP listen port ([lanTcpBase] by default). Use `0` for ephemeral.
  final int tcpBindPort;

  NetRole? role;
  String code = '';
  NetStatus status = NetStatus.idle;
  String error = '';
  List<RoomPlayer> players = [];
  RoomRules rules = RoomRules.defaults;
  String me = '';
  MatchStart? match;
  int lobbyAt = 0;
  int ping = 0;

  final List<void Function(Object? payload, String from)> _gameHandlers = [];
  final List<void Function(String peer)> _peerDropHandlers = [];
  String _joinName = '';

  TcpLanServer? _server;
  TcpLanClient? _client;
  LanBeaconHost? _beacon;
  LanBeaconGuest? _discovery;
  Timer? _joinTimer;
  Timer? _pingTimer;
  int _matchSeq = 0;
  int _gameSeq = 0;
  int _joinGeneration = 0;
  final Map<String, int> _lastGameSeq = {};
  final Map<String, CharId> _peerChars = {};
  HostEndpoint? _hostEndpoint;

  HostEndpoint? get hostEndpoint => _hostEndpoint;

  Future<void> hostRoom({
    required String name,
    required CharId charId,
    RoomRules? roomRules,
  }) async {
    if (role == NetRole.host && status == NetStatus.open) {
      updateHost(name: name, charId: charId, rules: roomRules);
      return;
    }
    await _startHost(name: name, charId: charId, rules: roomRules ?? rules);
  }

  Future<void> _startHost({
    required String name,
    required CharId charId,
    required RoomRules rules,
  }) async {
    await leaveRoom();
    role = NetRole.host;
    me = 'host';
    status = NetStatus.opening;
    this.rules = rules;
    code = makeLanCode();
    players = [
      RoomPlayer(peer: 'host', name: cleanPlayerName(name), charId: charId),
    ];
    error = '';
    match = null;
    lobbyAt = 0;
    ping = 0;
    notifyListeners();

    _server = TcpLanServer(
      maxGuests: maxLanPlayers - 1,
      onMessage: _onHostMessage,
      onPeerConnected: (_) {},
      onPeerDropped: _onGuestDropped,
    );
    var port = tcpBindPort;
    try {
      port = await _server!.bind(port: tcpBindPort);
    } catch (_) {
      // Preferred port busy — ephemeral fallback (QR/IP must include port).
      port = await _server!.bind(port: 0);
    }
    final ip = await pickLanIPv4() ?? '127.0.0.1';
    if (ip == '127.0.0.1') {
      // Soft signal only — hosting still works on loopback for local smoke tests.
      DiagnosticJournal.instance.crumb('lan_no_ipv4_fallback_loopback');
    }
    _hostEndpoint = HostEndpoint(ip: ip, port: port);

    _beacon = LanBeaconHost(udpPort: udpPort);
    await _beacon!.start(
      code: code,
      tcpPort: port,
      hostName: cleanPlayerName(name),
    );

    status = NetStatus.open;
    error = '';
    notifyListeners();
  }

  void updateHost({String? name, CharId? charId, RoomRules? rules}) {
    if (role != NetRole.host) return;
    var next = players.map((pl) {
      if (pl.peer != 'host') return pl;
      return RoomPlayer(
        peer: pl.peer,
        name: name ?? pl.name,
        charId: charId ?? pl.charId,
      );
    }).toList();
    if (charId != null) {
      next = next
          .map(
            (pl) => pl.peer != 'host' && pl.charId == charId
                ? RoomPlayer(
                    peer: pl.peer,
                    name: pl.name,
                    charId: freeChar(next, pl.charId, pl.peer),
                  )
                : pl,
          )
          .toList();
    }
    players = next;
    if (rules != null) {
      this.rules = this.rules.copyWith(
        mapId: rules.mapId,
        mode: rules.mode,
        difficulty: rules.difficulty,
        botsFill: rules.botsFill,
      );
    }
    _broadcastRoom();
    notifyListeners();
  }

  /// Cancels an in-flight [joinRoom] / discovery loop (e.g. user left Join screen).
  void cancelJoin() {
    if (status == NetStatus.connecting || status == NetStatus.opening) {
      unawaited(leaveRoom());
    } else {
      _joinGeneration++;
    }
  }

  Future<void> joinRoom({
    required String joinCode,
    required String name,
    required CharId charId,
  }) async {
    await leaveRoom();
    // Capture after leaveRoom (which bumps generation) so this attempt is valid.
    final gen = _joinGeneration;
    role = NetRole.guest;
    code = joinCode.toUpperCase();
    status = NetStatus.connecting;
    me = '';
    error = '';
    players = [];
    match = null;
    notifyListeners();

    _discovery = LanBeaconGuest(udpPort: udpPort);
    await _discovery!.startListening();
    if (gen != _joinGeneration) {
      await leaveRoom();
      return;
    }

    _joinTimer = Timer(Duration(milliseconds: joinTimeoutMs), () {
      if (gen != _joinGeneration) return;
      if (status == NetStatus.connecting) {
        error =
            "Room $code isn't answering. Check you're on the same Wi-Fi or hotspot as the host, and that the code is right.";
        status = NetStatus.error;
        unawaited(leaveRoom());
        notifyListeners();
      }
    });

    while (status == NetStatus.connecting) {
      if (gen != _joinGeneration) return;
      final hit = _discovery!.hitForCode(code);
      if (hit != null) {
        await _connectGuest(hit.ip, hit.port, name: name, charId: charId);
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
  }

  Future<void> joinByAddress(
    String ip,
    int port, {
    String? joinCode,
    required String name,
    required CharId charId,
  }) async {
    await leaveRoom();
    final gen = _joinGeneration;
    role = NetRole.guest;
    code = (joinCode ?? '').toUpperCase();
    status = NetStatus.connecting;
    error = '';
    notifyListeners();
    _joinTimer = Timer(Duration(milliseconds: joinTimeoutMs), () {
      if (gen != _joinGeneration) return;
      if (status == NetStatus.connecting) {
        error = 'Timed out connecting to $ip:$port.';
        status = NetStatus.error;
        unawaited(leaveRoom());
        notifyListeners();
      }
    });
    if (gen != _joinGeneration) return;
    await _connectGuest(ip, port, name: name, charId: charId);
  }

  Future<void> _connectGuest(
    String ip,
    int port, {
    required String name,
    required CharId charId,
  }) async {
    _client = TcpLanClient(
      onMessage: _onGuestMessage,
      onDropped: () {
        final wasGuest = role == NetRole.guest;
        final wasLive = status == NetStatus.connected ||
            status == NetStatus.connecting;
        // Stop ping / socket immediately so long-session guests do not leak timers.
        _stopGuestTransport();
        if (wasGuest && wasLive) {
          status = NetStatus.closed;
          if (error.isEmpty) {
            error = 'The host closed the room.';
          }
          notifyListeners();
        }
      },
    );
    try {
      await _client!.connect(ip, port);
    } catch (_) {
      _joinTimer?.cancel();
      status = NetStatus.error;
      error = 'Could not reach the host at $ip:$port.';
      notifyListeners();
      return;
    }
    _joinTimer?.cancel();
    await _discovery?.stopListening();
    _discovery = null;
    _joinName = cleanPlayerName(name);
    me = '';
    status = NetStatus.connected;
    error = '';
    _peerChars.clear();
    notifyListeners();

    _pingTimer = Timer.periodic(
      const Duration(milliseconds: lanPingIntervalMs),
      (_) => _client?.send(pingMsg(_monoMs())),
    );
    _client!.send(helloMsg(name: _joinName, charId: charId));
  }

  void pickChar(CharId charId) {
    if (role == NetRole.guest) {
      _client?.send(pickMsg(charId));
    } else {
      updateHost(charId: charId);
    }
  }

  MatchStart? startMatch() {
    if (role != NetRole.host) return null;
    final m = MatchStart(
      id: ++_matchSeq,
      roster: List<RoomPlayer>.from(players),
      mapId: rules.mapId,
      mode: rules.mode,
      difficulty: rules.difficulty,
      botsFill: rules.botsFill,
    );
    match = m;
    _server?.sendAll(startMsg(m));
    notifyListeners();
    return m;
  }

  void backToLobby() {
    if (role != NetRole.host) return;
    match = null;
    lobbyAt = DateTime.now().millisecondsSinceEpoch;
    _server?.sendAll(lobbyMsg());
    notifyListeners();
  }

  void sendGame(Object? payload, {String? to}) {
    final seq = ++_gameSeq;
    final msg = gameMsg(payload, seq: seq);
    // Snapshots latest-wins under backpressure; inputs are also coalescable.
    final kind = payload is Snapshot
        ? LanLineKind.snapshot
        : payload is InputMsg
        ? LanLineKind.input
        : LanLineKind.reliable;
    if (role == NetRole.guest) {
      _client?.send(msg, kind: kind);
    } else if (to != null) {
      _server?.send(to, msg, kind: kind);
    } else {
      _server?.sendAll(msg, kind: kind);
    }
  }

  VoidCallback onGame(void Function(Object? payload, String from) handler) {
    _gameHandlers.add(handler);
    return () => _gameHandlers.remove(handler);
  }

  /// Mid-match / lobby peer disconnect (host: guest dropped).
  VoidCallback onPeerDropped(void Function(String peer) handler) {
    _peerDropHandlers.add(handler);
    return () => _peerDropHandlers.remove(handler);
  }

  /// Cancels guest ping + TCP without clearing lobby role/status (Phase 15).
  void _stopGuestTransport() {
    _pingTimer?.cancel();
    _pingTimer = null;
    final c = _client;
    _client = null;
    if (c != null) {
      unawaited(c.disconnect());
    }
  }

  /// Last non-PII disconnect reason retained after [leaveRoom] clears live [error].
  String lastDisconnectReason = '';
  bool _closing = false;

  Future<void> leaveRoom({String? reason}) async {
    _joinGeneration++;
    _joinTimer?.cancel();
    _joinTimer = null;
    _pingTimer?.cancel();
    _pingTimer = null;
    await _beacon?.stop();
    _beacon = null;
    await _discovery?.stopListening();
    _discovery = null;
    await _server?.close();
    _server = null;
    await _client?.disconnect();
    _client = null;
    _peerChars.clear();
    _lastGameSeq.clear();
    _gameHandlers.clear();
    _peerDropHandlers.clear();
    _hostEndpoint = null;
    final sticky = (reason != null && reason.trim().isNotEmpty)
        ? reason.trim()
        : (error.trim().isNotEmpty ? error.trim() : '');
    if (sticky.isNotEmpty) {
      lastDisconnectReason = sticky;
    }
    // Always clear live error after capturing sticky reason.
    error = '';
    final hadRole = role != null;
    if (hadRole) {
      role = null;
      code = '';
      status = NetStatus.idle;
      players = [];
      rules = RoomRules.defaults;
      me = '';
      match = null;
      lobbyAt = 0;
      ping = 0;
    }
    // Avoid notify after [dispose] (async leave from dispose must not wake listeners).
    if (!_closing && hadRole) {
      notifyListeners();
    }
  }

  void _broadcastRoom() {
    _server?.sendAll(roomMsg(players: players, rules: rules));
  }

  void _onHostMessage(String peer, JsonMap msg) {
    final t = msg['t'] as String?;
    switch (t) {
      case 'hello':
        // Reject before mutating roster so mid-match joins never ghost a slot.
        if (match != null && status == NetStatus.open) {
          _server?.send(
            peer,
            kickMsg('A match is under way. Join again once it finishes.'),
          );
          return;
        }
        if (players.length >= maxLanPlayers) {
          _server?.send(peer, kickMsg('That room is full (4 players).'));
          return;
        }
        if (players.any((p) => p.peer == peer)) return;
        final helloName = cleanPlayerName(msg['name'] as String? ?? '');
        final want = _charFromWire(msg['charId'] as String?);
        final next = [
          ...players,
          RoomPlayer(
            peer: peer,
            name: helloName,
            charId: freeChar(players, want, peer),
          ),
        ];
        players = next;
        _peerChars[peer] = next.last.charId;
        _broadcastRoom();
        notifyListeners();
      case 'pick':
        final pick = _charFromWire(msg['charId'] as String?);
        players = players
            .map(
              (pl) => pl.peer == peer
                  ? RoomPlayer(
                      peer: pl.peer,
                      name: pl.name,
                      charId: freeChar(players, pick, peer),
                    )
                  : pl,
            )
            .toList();
        _broadcastRoom();
        notifyListeners();
      case 'ping':
        _server?.send(peer, pongMsg((msg['at'] as num?)?.toDouble() ?? 0));
      case 'game':
        if (!_acceptGameSeq(peer, msg)) break;
        final payload = gamePayloadFromJson(msg['d']);
        for (final h in _gameHandlers) {
          h(payload, peer);
        }
      default:
        break;
    }
  }

  bool _acceptGameSeq(String from, JsonMap msg) {
    final seq = msg['seq'];
    if (seq is! num) return true;
    final n = seq.toInt();
    final prev = _lastGameSeq[from] ?? 0;
    if (n <= prev) return false;
    _lastGameSeq[from] = n;
    return true;
  }

  void _onGuestDropped(String peer) {
    final had = players.any((p) => p.peer == peer);
    if (had) {
      players = players.where((p) => p.peer != peer).toList();
      _peerChars.remove(peer);
      _lastGameSeq.remove(peer);
      if (match == null) {
        _broadcastRoom();
      }
      notifyListeners();
    }
    for (final h in List<void Function(String)>.from(_peerDropHandlers)) {
      h(peer);
    }
  }

  void _onGuestMessage(JsonMap msg) {
    final t = msg['t'] as String?;
    switch (t) {
      case 'room':
        players = (msg['players'] as List<dynamic>? ?? const [])
            .whereType<Map>()
            .map((e) => roomPlayerFromJson(Map<String, dynamic>.from(e)))
            .toList();
        if (role == NetRole.guest) {
          for (final p in players) {
            if (p.peer != 'host' && p.name == _joinName) {
              me = p.peer;
              break;
            }
          }
        }
        rules = roomRulesFromJson(
          Map<String, dynamic>.from(msg['rules'] as Map? ?? const {}),
        );
        notifyListeners();
      case 'start':
        final raw = msg['match'];
        if (raw is Map) {
          match = matchStartFromJson(Map<String, dynamic>.from(raw));
          notifyListeners();
        }
      case 'lobby':
        match = null;
        lobbyAt = DateTime.now().millisecondsSinceEpoch;
        notifyListeners();
      case 'kick':
        error = msg['reason'] as String? ?? 'Kicked from the room.';
        status = NetStatus.error;
        unawaited(leaveRoom());
        notifyListeners();
      case 'pong':
        final at = (msg['at'] as num?)?.toDouble() ?? 0;
        ping = (_monoMs() - at).round();
        notifyListeners();
      case 'game':
        if (!_acceptGameSeq('host', msg)) break;
        final payload = gamePayloadFromJson(msg['d']);
        for (final h in _gameHandlers) {
          h(payload, 'host');
        }
      default:
        break;
    }
  }

  CharId _charFromWire(String? s) {
    if (s == null) return CharId.mango;
    return CharId.values.firstWhere(
      (c) => c.name == s,
      orElse: () => CharId.mango,
    );
  }

  @override
  void dispose() {
    _closing = true;
    unawaited(leaveRoom());
    super.dispose();
  }
}
