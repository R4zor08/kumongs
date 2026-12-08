/// UDP LAN room discovery (host beacon + guest listener).
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'lan_constants.dart';

class DiscoveryHit {
  DiscoveryHit({
    required this.code,
    required this.ip,
    required this.port,
    required this.hostName,
    required this.lastSeen,
  });

  final String code;
  final String ip;
  final int port;
  final String hostName;
  final DateTime lastSeen;
}

class LanBeaconHost {
  LanBeaconHost({this.udpPort = lanUdpPort, InternetAddress? broadcastAddress})
    : broadcastAddress = broadcastAddress ?? InternetAddress('255.255.255.255');

  final int udpPort;
  final InternetAddress broadcastAddress;

  RawDatagramSocket? _socket;
  Timer? _timer;
  String _code = '';
  int _tcpPort = 0;
  String _hostName = '';

  Future<void> start({
    required String code,
    required int tcpPort,
    required String hostName,
  }) async {
    await stop();
    _code = code;
    _tcpPort = tcpPort;
    _hostName = hostName;
    _socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, udpPort);
    _socket!.broadcastEnabled = true;
    _send();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _send());
  }

  void _send() {
    final sock = _socket;
    if (sock == null) return;
    final payload = utf8.encode('$lanBeaconMagic|$_code|$_tcpPort|$_hostName');
    sock.send(payload, broadcastAddress, udpPort);
  }

  Future<void> stop() async {
    _timer?.cancel();
    _timer = null;
    _socket?.close();
    _socket = null;
  }
}

class LanBeaconGuest {
  LanBeaconGuest({this.udpPort = lanUdpPort});

  final int udpPort;

  RawDatagramSocket? _socket;
  StreamSubscription<RawSocketEvent>? _sub;
  final Map<String, DiscoveryHit> _hits = {};

  Map<String, DiscoveryHit> get hits => Map.unmodifiable(_hits);

  Future<void> startListening() async {
    await stopListening();
    _socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, udpPort);
    _sub = _socket!.listen((event) {
      if (event != RawSocketEvent.read) return;
      final dg = _socket!.receive();
      if (dg == null) return;
      final text = utf8.decode(dg.data, allowMalformed: true);
      _parse(text, dg.address.address);
    });
  }

  void _parse(String text, String ip) {
    final parts = text.split('|');
    if (parts.length < 4) return;
    if (parts[0] != lanBeaconMagic) return;
    final code = parts[1].toUpperCase();
    final port = int.tryParse(parts[2]);
    if (code.isEmpty || port == null || port <= 0) return;
    final name = parts.sublist(3).join('|');
    _hits[code] = DiscoveryHit(
      code: code,
      ip: ip,
      port: port,
      hostName: name,
      lastSeen: DateTime.now(),
    );
  }

  /// Returns a fresh hit (seen within 5s). Stale beacons are pruned.
  DiscoveryHit? hitForCode(String code) {
    _pruneStale();
    return _hits[code.toUpperCase()];
  }

  void _pruneStale({Duration maxAge = const Duration(seconds: 5)}) {
    final now = DateTime.now();
    _hits.removeWhere((_, h) => now.difference(h.lastSeen) > maxAge);
  }

  Future<void> stopListening() async {
    await _sub?.cancel();
    _sub = null;
    _socket?.close();
    _socket = null;
    _hits.clear();
  }

  void dispose() {
    unawaited(stopListening());
  }
}
