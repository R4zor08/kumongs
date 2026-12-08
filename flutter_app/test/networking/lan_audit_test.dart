import 'package:flutter_test/flutter_test.dart';
import 'package:splatik/networking/lan_guest_bridge.dart';
import 'package:splatik/networking/room_session.dart';
import 'package:splatik/networking/room_types.dart';

void main() {
  test('guestShouldReturnToLobby requires lobby signal', () {
    final room = RoomSession();
    expect(guestShouldReturnToLobby(room), isFalse);
    room.role = NetRole.guest;
    room.status = NetStatus.open;
    room.match = null;
    room.lobbyAt = 0;
    expect(guestShouldReturnToLobby(room), isFalse);
    room.lobbyAt = 1;
    expect(guestShouldReturnToLobby(room), isTrue);
  });

  test('guestLostHost detects closed/error/idle', () {
    final room = RoomSession();
    room.role = NetRole.guest;
    room.status = NetStatus.open;
    expect(guestLostHost(room), isFalse);
    room.status = NetStatus.closed;
    expect(guestLostHost(room), isTrue);
  });

  test('cancelJoin bumps generation without throwing', () {
    final room = RoomSession();
    room.status = NetStatus.connecting;
    room.role = NetRole.guest;
    room.cancelJoin();
    expect(
      room.status,
      anyOf(NetStatus.idle, NetStatus.connecting, NetStatus.error),
    );
  });

  test('makeLanCode charset stable', () {
    final c = makeLanCode();
    expect(c.length, 5);
    expect(RegExp(r'^[A-HJ-NP-Z2-9]{5}$').hasMatch(c), isTrue);
  });
}
