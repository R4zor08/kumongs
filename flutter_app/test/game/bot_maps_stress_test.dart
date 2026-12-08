import 'package:flutter_test/flutter_test.dart';
import 'package:splatik/data/game_content.dart';
import 'package:splatik/game/engine/engine.dart';
import 'package:splatik/game/terrain/terrain.dart';

/// Short sims across all maps × difficulties with idle local + active bots.
void main() {
  setUp(clearTerrainCache);

  test('8s on every map × difficulty: bots stay walkable, pathBudget ok', () {
    for (final mapId in MapId.values) {
      for (final diff in Difficulty.values) {
        clearTerrainCache();
        final g = createGame(
          CreateGameOptions(
            charId: CharId.mango,
            mapId: mapId,
            mode: ModeId.tagRush,
            difficulty: diff,
            nickname: 'Stress',
            seed: mapId.index * 17 + diff.index,
            lite: true,
          ),
        );

        final clock = FixedTimestep();
        var wall = 0.0;
        while (wall < 8.0 && g.phase != Phase.over) {
          clock.advance(1 / 60, (dt) {
            step(g, dt, Input.idle);
            expect(g.pathBudget, greaterThanOrEqualTo(0));
          });
          wall += 1 / 60;
        }
        for (final f in g.fighters) {
          if (f.alive) {
            expect(
              feetFit(g.terrain, f.x, f.y),
              isTrue,
              reason: '$mapId $diff ${f.id}',
            );
          }
        }
      }
    }
  }, timeout: const Timeout(Duration(minutes: 3)));
}
