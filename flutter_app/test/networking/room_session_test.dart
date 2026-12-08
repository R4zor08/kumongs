import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:splatik/data/ids.dart';
import 'package:splatik/networking/room_session.dart';
import 'package:splatik/networking/room_types.dart';

Future<void> _waitUntil(
  bool Function() ok, {
  Duration timeout = const Duration(seconds: 10),
}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    if (ok()) return;
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
  fail('condition not met before timeout');
}

void main() {
  test('host and guest loopback session', () async {
    final r = math.Random();
    final udp = 35000 + r.nextInt(2000);
    final host = RoomSession(udpPort: udp, tcpBindPort: 0);
    final guest = RoomSession(udpPort: udp + 1);

    addTearDown(() async {
      await host.leaveRoom();
      await guest.leaveRoom();
      host.dispose();
      guest.dispose();
    });

    await host.hostRoom(
      name: 'HostPlayer',
      charId: CharId.mango,
      roomRules: RoomRules.defaults,
    );
    expect(host.status, NetStatus.open);
    expect(host.hostEndpoint, isNotNull);

    final ep = host.hostEndpoint!;
    await guest.joinByAddress(
      ep.ip == '0.0.0.0' ? '127.0.0.1' : ep.ip,
      ep.port,
      joinCode: host.code,
      name: 'GuestPlayer',
      charId: CharId.tiki,
    );

    await _waitUntil(
      () => host.players.length == 2 && guest.players.length == 2,
    );
    expect(guest.status, NetStatus.connected);
    expect(host.players.length, 2);
    expect(guest.players.any((p) => p.name == 'GuestPlayer'), isTrue);

    final started = host.startMatch();
    expect(started, isNotNull);

    await _waitUntil(() => guest.match != null);
    expect(guest.match!.roster.length, 2);

    await host.leaveRoom();
    await guest.leaveRoom();
    expect(host.status, NetStatus.idle);
    expect(guest.status, NetStatus.idle);
  }, timeout: const Timeout(Duration(seconds: 10)));
}
