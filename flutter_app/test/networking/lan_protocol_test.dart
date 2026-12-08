import 'package:flutter_test/flutter_test.dart';
import 'package:splatik/data/ids.dart';
import 'package:splatik/game/engine/engine.dart';
import 'package:splatik/networking/lan_messages.dart';
import 'package:splatik/networking/netsync.dart';
import 'package:splatik/networking/room_session.dart';
import 'package:splatik/networking/room_types.dart';
import 'package:splatik/game/terrain/terrain.dart';

void main() {
  setUp(() => clearTerrainCache());

  test('makeLanCode uses valid charset and length', () {
    for (var i = 0; i < 20; i++) {
      final c = makeLanCode();
      expect(c.length, 5);
      expect(RegExp(r'^[A-HJ-NP-Z2-9]{5}$').hasMatch(c), isTrue);
    }
  });

  test('room and game message roundtrip', () {
    final room = roomMsg(
      players: const [
        RoomPlayer(peer: 'host', name: 'Host', charId: CharId.mango),
      ],
      rules: RoomRules.defaults,
    );
    final decoded = tryDecodeLine(encodeLine(room));
    expect(decoded, isNotNull);
    expect(decoded!['t'], 'room');

    final snap = makeSnapshot(
      createGame(
        const CreateGameOptions(
          charId: CharId.mango,
          mapId: MapId.seasideMarket,
          mode: ModeId.tagRush,
          difficulty: Difficulty.standard,
          nickname: 'H',
          host: true,
          roster: [
            RosterEntry(charId: CharId.mango, name: 'A', ctrl: Control.remote),
            RosterEntry(charId: CharId.tiki, name: 'B', ctrl: Control.remote),
          ],
        ),
      ),
    );
    final game = gameMsg(snap, seq: 1);
    final line = encodeLine(game);
    final back = tryDecodeLine(line)!;
    expect(back['t'], 'game');
    final payload = gamePayloadFromJson(back['d']);
    expect(payload, isA<Snapshot>());
  });

  test('RemoteInputs roll/lob counters', () {
    final ri = RemoteInputs();
    ri.receive(
      CharId.mango,
      const InputMsg(
        mx: 1,
        my: 0,
        aim: 0,
        ad: 1,
        fire: false,
        refill: false,
        roll: 1,
        lob: 0,
      ),
    );
    expect(ri.inputs[CharId.mango]!.roll, isTrue);
    ri.consumed();
    expect(ri.inputs[CharId.mango]!.roll, isFalse);
    ri.receive(
      CharId.mango,
      const InputMsg(
        mx: 0,
        my: 0,
        aim: null,
        ad: null,
        fire: false,
        refill: false,
        roll: 1,
        lob: 2,
      ),
    );
    expect(ri.inputs[CharId.mango]!.lob, isTrue);
  });

  test('makeSnapshot apply and GuestSync.frame', () {
    final hostGame = createGame(
      const CreateGameOptions(
        charId: CharId.mango,
        mapId: MapId.seasideMarket,
        mode: ModeId.tagRush,
        difficulty: Difficulty.standard,
        nickname: 'Host',
        host: true,
        roster: [
          RosterEntry(charId: CharId.mango, name: 'A', ctrl: Control.local),
          RosterEntry(charId: CharId.tiki, name: 'B', ctrl: Control.remote),
        ],
      ),
    );
    final snap = makeSnapshot(hostGame);
    final guestGame = createGame(
      const CreateGameOptions(
        charId: CharId.mango,
        mapId: MapId.seasideMarket,
        mode: ModeId.tagRush,
        difficulty: Difficulty.standard,
        nickname: 'Guest',
        roster: [
          RosterEntry(charId: CharId.mango, name: 'A', ctrl: Control.local),
          RosterEntry(charId: CharId.tiki, name: 'B', ctrl: Control.remote),
        ],
      ),
    );
    final sync = GuestSync(guestGame);
    sync.apply(snap, (_) {});
    expect(() {
      sync.frame(
        1 / 60,
        guestGame.fighters.first,
        Input.idle,
      );
    }, returnsNormally);
  });
}