import 'package:flutter_test/flutter_test.dart';
import 'package:splatik/data/ids.dart';
import 'package:splatik/game/engine/engine.dart';
import 'package:splatik/game/terrain/terrain.dart';

void main() {
  setUp(clearTerrainCache);

  test('repeated createGame + step + dispose resources does not throw', () {
    for (var i = 0; i < 12; i++) {
      clearTerrainCache();
      final g = createGame(
        CreateGameOptions(
          charId: CharId.mango,
          mapId: MapId.seasideMarket,
          mode: ModeId.tagRush,
          difficulty: Difficulty.standard,
          nickname: 'Loop$i',
          seed: 100 + i,
        ),
      );
      final clock = FixedTimestep();
      var wall = 0.0;
      while (wall < 1.0) {
        clock.advance(1 / 60, (dt) {
          step(g, dt, Input.idle);
        });
        wall += 1 / 60;
      }
      expect(g.fighters.length, 4);
      expect(g.phase, isNot(Phase.over));
      g.pendingSplats.clear();
      g.shots.clear();
      g.lobs.clear();
      g.particles.clear();
      g.floaters.clear();
    }
    clearTerrainCache();
  });

  test('solo-style zeroed input does not self-propel the local fighter', () {
    final g = createGame(
      CreateGameOptions(
        charId: CharId.mango,
        mapId: MapId.seasideMarket,
        mode: ModeId.tagRush,
        difficulty: Difficulty.chill,
        nickname: 'Pause',
        seed: 7,
        // Bots still run; pin movement by freezing everyone else as eliminated.
        lite: true,
      ),
    );
    final clock = FixedTimestep();
    var wall = 0.0;
    while (g.phase == Phase.countdown) {
      clock.advance(1 / 60, (dt) => step(g, dt, Input.idle));
      wall += 1 / 60;
      if (wall > 5) break;
    }
    for (final f in g.fighters) {
      if (!f.isPlayer) {
        f.alive = false;
        f.eliminated = true;
      }
    }
    g.shots.clear();
    g.lobs.clear();
    final me = myFighter(g)
      ..vx = 0
      ..vy = 0;
    final x0 = me.x;
    final y0 = me.y;
    for (var i = 0; i < 60; i++) {
      step(g, 1 / 60, Input.idle);
    }
    expect(me.x, closeTo(x0, 1e-6));
    expect(me.y, closeTo(y0, 1e-6));
  });

  test(
    'match timer reaches over via duration for tag rush when time expires',
    () {
      final g = createGame(
        CreateGameOptions(
          charId: CharId.mango,
          mapId: MapId.seasideMarket,
          mode: ModeId.tagRush,
          difficulty: Difficulty.standard,
          nickname: 'Clock',
          seed: 3,
          lite: true,
        ),
      );
      // Force near end of match
      g.time = g.duration - 0.05;
      g.phase = Phase.play;
      for (var i = 0; i < 10; i++) {
        step(g, 1 / 60, Input.idle);
        if (g.phase == Phase.over) break;
      }
      expect(g.phase, Phase.over);
      expect(g.winner, isNotNull);
      final result = buildResult(g);
      expect(result.winnerIds, isNotEmpty);
      expect(result.mapId, MapId.seasideMarket);
    },
  );
}
