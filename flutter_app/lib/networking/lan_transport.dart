/// TCP line-delimited JSON transport for LAN room play.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'lan_messages.dart';

typedef LanMessageHandler = void Function(String peer, JsonMap msg);
typedef PeerDropHandler = void Function(String peer);

/// Drop oldest gameplay lines when the peer cannot drain fast enough.
const int maxQueuedLanLines = 48;

enum LanLineKind {
  /// Keep under backpressure (hello / room / start / kick).
  reliable,

  /// Latest-wins: older queued snapshots may be replaced.
  snapshot,

  /// Guest inputs — prefer newest; duplicates ok to drop under pressure.
  input,
}

class _QueuedLine {
  _QueuedLine(this.kind, this.line);
  final LanLineKind kind;
  final String line;
}

/// Drop oldest gameplay lines when the peer cannot drain fast enough.
class _LineWriter {
  _LineWriter(this._socket);

  final Socket _socket;
  final List<_QueuedLine> _queue = [];
  bool _busy = false;

  void enqueue(String line, {LanLineKind kind = LanLineKind.reliable}) {
    if (kind == LanLineKind.snapshot) {
      // Keep only the newest snapshot in the outbound queue (Phase 14).
      _queue.removeWhere((e) => e.kind == LanLineKind.snapshot);
    }
    if (_queue.length >= maxQueuedLanLines) {
      final dropIdx = _queue.indexWhere((e) => e.kind != LanLineKind.reliable);
      if (dropIdx >= 0) {
        _queue.removeAt(dropIdx);
      } else {
        _queue.removeAt(0);
      }
    }
    _queue.add(_QueuedLine(kind, line));
    unawaited(_drain());
  }

  Future<void> _drain() async {
    if (_busy) return;
    _busy = true;
    drainLoop:
    while (_queue.isNotEmpty) {
      final item = _queue.removeAt(0);
      try {
        _socket.write(item.line);
        await _socket.flush();
      } catch (_) {
        _queue.clear();
        break drainLoop;
      }
    }
    _busy = false;
    if (_queue.isNotEmpty) unawaited(_drain());
  }

  Future<void> close() async {
    _queue.clear();
    try {
      await _socket.flush();
      await _socket.close();
    } catch (_) {}
  }
}

class _PeerSocket {
  _PeerSocket({
    required this.peer,
    required this.socket,
    required this.onMessage,
    required this.onDrop,
  }) : writer = _LineWriter(socket) {
    final units = <int>[];
    _sub = socket.listen(
      (data) {
        units.addAll(data);
        while (true) {
          final i = units.indexOf(10); // \n
          if (i < 0) break;
          final line = utf8.decode(units.sublist(0, i), allowMalformed: true);
          units.removeRange(0, i + 1);
          final msg = tryDecodeLine(line);
          if (msg != null) onMessage(peer, msg);
        }
        if (units.length > 512 * 1024) {
          units.clear();
        }
      },
      onDone: () => onDrop(peer),
      onError: (_) => onDrop(peer),
      cancelOnError: true,
    );
  }

  final String peer;
  final Socket socket;
  final LanMessageHandler onMessage;
  final PeerDropHandler onDrop;
  final _LineWriter writer;
  late final StreamSubscription<List<int>> _sub;

  void send(JsonMap msg, {LanLineKind kind = LanLineKind.reliable}) =>
      writer.enqueue(encodeLine(msg), kind: kind);

  Future<void> close() async {
    await _sub.cancel();
    await writer.close();
  }
}

/// Host-side TCP server (up to [maxGuests] clients).
class TcpLanServer {
  TcpLanServer({
    required this.onMessage,
    required this.onPeerConnected,
    required this.onPeerDropped,
    this.maxGuests = 3,
  });

  final LanMessageHandler onMessage;
  final void Function(String peer) onPeerConnected;
  final PeerDropHandler onPeerDropped;
  final int maxGuests;

  ServerSocket? _server;
  final Map<String, _PeerSocket> _peers = {};
  int _nextId = 1;
  int _boundPort = 0;

  int get port => _boundPort;

  Future<int> bind({InternetAddress? address, int port = 0}) async {
    await close();
    _server = await ServerSocket.bind(address ?? InternetAddress.anyIPv4, port);
    _boundPort = _server!.port;
    _server!.listen((client) {
      if (_peers.length >= maxGuests) {
        try {
          final kick = encodeLine(kickMsg('That room is full (4 players).'));
          client.write(kick);
          unawaited(client.flush().then((_) => client.close()));
        } catch (_) {
          client.destroy();
        }
        return;
      }
      final peer = 'guest-${_nextId++}';
      final ps = _PeerSocket(
        peer: peer,
        socket: client,
        onMessage: onMessage,
        onDrop: _dropPeer,
      );
      _peers[peer] = ps;
      onPeerConnected(peer);
    });
    return _boundPort;
  }

  void send(
    String peer,
    JsonMap msg, {
    LanLineKind kind = LanLineKind.reliable,
  }) => _peers[peer]?.send(msg, kind: kind);

  void broadcast(
    JsonMap msg, {
    String? except,
    LanLineKind kind = LanLineKind.reliable,
  }) {
    for (final e in _peers.entries) {
      if (e.key == except) continue;
      e.value.send(msg, kind: kind);
    }
  }

  void sendAll(JsonMap msg, {LanLineKind kind = LanLineKind.reliable}) {
    for (final p in _peers.values) {
      p.send(msg, kind: kind);
    }
  }

  void _dropPeer(String peer) {
    final ps = _peers.remove(peer);
    if (ps != null) {
      unawaited(ps.close());
      onPeerDropped(peer);
    }
  }

  Future<void> close() async {
    final closing = _peers.values.map((p) => p.close()).toList();
    _peers.clear();
    await Future.wait(closing);
    await _server?.close();
    _server = null;
    _boundPort = 0;
  }
}

/// Guest connection to the host.
class TcpLanClient {
  TcpLanClient({required this.onMessage, required this.onDropped});

  final void Function(JsonMap msg) onMessage;
  final VoidCallback onDropped;

  _PeerSocket? _peer;
  bool get connected => _peer != null;

  Future<void> connect(String host, int port) async {
    await disconnect();
    final socket = await Socket.connect(host, port);
    _peer = _PeerSocket(
      peer: 'host',
      socket: socket,
      onMessage: (_, msg) => onMessage(msg),
      onDrop: (_) {
        _peer = null;
        onDropped();
      },
    );
  }

  void send(JsonMap msg, {LanLineKind kind = LanLineKind.reliable}) =>
      _peer?.send(msg, kind: kind);

  Future<void> disconnect() async {
    final p = _peer;
    _peer = null;
    if (p != null) await p.close();
  }
}

typedef VoidCallback = void Function();
