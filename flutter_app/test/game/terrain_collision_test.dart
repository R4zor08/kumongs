import 'package:flutter_test/flutter_test.dart';
import 'package:splatik/data/game_content.dart';
import 'package:splatik/game/engine/engine.dart';
import 'package:splatik/game/terrain/terrain.dart';

void main() {
  setUp(clearTerrainCache);

  test('all 10 maps have terrain layouts and four valid spawns', () {
    expect(MapId.values.length, 10);
    expect(terrainLayouts.length, 10);
    for (final id in MapId.values) {
      final map = mapById(id);
      final t = buildTerrain(map);
      expect(t.spawns.length, greaterThanOrEqualTo(4), reason: '$id spawns');
      for (final s in t.spawns) {
        expect(
          feetFit(t, s.x, s.y),
          isTrue,
          reason: '$id spawn (${s.x},${s.y})',
        );
        expect(s.x, inInclusiveRange(RADIUS, W - RADIUS));
        expect(s.y, inInclusiveRange(RADIUS, H - RADIUS));
      }
    }
  });

  test('solid obstacles block feet movement on every map', () {
    for (final id in MapId.values) {
      final map = mapById(id);
      if (map.obstacles.isEmpty) continue;
      final t = buildTerrain(map);
      final o = map.obstacles.first;
      final cx = o.x + o.w / 2;
      final cy = o.y + o.h / 2;
      // Center of a solid obstacle should not fit feet.
      expect(feetFit(t, cx, cy), isFalse, reason: '$id obstacle ${o.kind}');
    }
  });

  test(
    'rolling / sprint-sized steps cannot tunnel through stall/crate/rock',
    () {
      final map = mapById(MapId.seasideMarket);
      final t = buildTerrain(map);
      final stall = map.obstacles.firstWhere(
        (o) => o.kind == ObstacleKind.stall,
      );
      // Approach from left with a large delta (low FPS / roll-like).
      final startX = stall.x - RADIUS - 4;
      final y = stall.y + stall.h / 2;
      expect(feetFit(t, startX, y), isTrue);
      final res = moveFeet(t, startX, y, stall.w + 80, 0);
      expect(res.x, lessThan(stall.x + stall.w / 2));
      expect(feetFit(t, res.x, res.y), isTrue);
    },
  );

  test('diagonal corner slide does not enter blocked cells', () {
    final map = mapById(MapId.barangayPlaza);
    final t = buildTerrain(map);
    final o = map.obstacles.first;
    final x0 = o.x - RADIUS - 2;
    final y0 = o.y - RADIUS - 2;
    final res = moveFeet(t, x0, y0, 120, 120);
    expect(feetFit(t, res.x, res.y), isTrue);
    expect(feetFit(t, o.x + o.w / 2, o.y + o.h / 2), isFalse);
  });

  test(
    'bots and players share the same terrain for createGame on all maps',
    () {
      for (final id in MapId.values) {
        final g = createGame(
          CreateGameOptions(
            charId: CharId.mango,
            mapId: id,
            mode: ModeId.tagRush,
            difficulty: Difficulty.chill,
            nickname: 'Nav',
            seed: 1,
            lite: true,
          ),
        );
        expect(g.terrain.spawns.length, greaterThanOrEqualTo(4));
        for (final f in g.fighters) {
          expect(feetFit(g.terrain, f.x, f.y), isTrue, reason: '$id ${f.id}');
        }
        // Pathfinding should return a path or empty — never throw.
        final a = g.fighters[0];
        final b = g.fighters[1];
        final path = findPath(g.terrain, a.x, a.y, b.x, b.y);
        expect(path, isNotNull);
      }
    },
  );

  test('repeated rapid collision interactions stay walkable', () {
    final map = mapById(MapId.bambooForest);
    final t = buildTerrain(map);
    var x = 200.0;
    var y = 200.0;
    final rng = DateTime.now().microsecondsSinceEpoch;
    for (var i = 0; i < 200; i++) {
      final dx = ((i * 37 + rng) % 17 - 8) * 12.0;
      final dy = ((i * 19 + rng) % 17 - 8) * 12.0;
      final res = moveFeet(t, x, y, dx, dy);
      expect(feetFit(t, res.x, res.y), isTrue);
      x = res.x;
      y = res.y;
    }
  });
}
