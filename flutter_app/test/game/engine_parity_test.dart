import 'package:flutter_test/flutter_test.dart';
import 'package:splatik/core/constants.dart';
import 'package:splatik/data/ids.dart';
import 'package:splatik/game/engine/engine.dart';
import 'package:splatik/game/terrain/terrain.dart';

GameState _seasideGame({int? seed}) => createGame(
      CreateGameOptions(
        charId: CharId.mango,
        mapId: MapId.seasideMarket,
        mode: ModeId.tagRush,
        difficulty: Difficulty.standard,
        nickname: 'Test',
        seed: seed,
      ),
    );

void main() {
  setUp(() => clearTerrainCache());

  group('createGame', () {
    test('countdown phase, four fighters, seaside spawns', () {
      final g = _seasideGame();
      expect(g.phase, Phase.countdown);
      expect(g.time, closeTo(-COUNTDOWN, 1e-9));
      expect(g.fighters.length, 4);
      expect(myFighter(g).isPlayer, isTrue);
      expect(myFighter(g).id, CharId.mango);

      final near = [
        (130.0, 120.0),
        (1470.0, 760.0),
        (1470.0, 120.0),
        (130.0, 760.0),
      ];
      for (var i = 0; i < g.fighters.length; i++) {
        final f = g.fighters[i];
        final e = near[i];
        expect(f.x, closeTo(e.$1, 80));
        expect(f.y, closeTo(e.$2, 80));
      }
    });
  });

  group('constants', () {
    test('public engine consts match TS / core', () {
      expect(W, arenaWidth);
      expect(H, arenaHeight);
      expect(RADIUS, fighterRadius);
      expect(SHOT_DMG, 25);
      expect(LOB_DMG, 34);
      expect(KO_HEAL, 0.5);
      expect(COUNTDOWN, 3.4);
      expect(SHOT_SPEED, 920);
    });
  });

  group('FixedTimestep', () {
    GameState simAtFps(double fps, int seed) {
      final g = _seasideGame(seed: seed);
      final clock = FixedTimestep();
      const wallSeconds = 2.0;
      final dtFrame = 1 / fps;
      var elapsed = 0.0;
      const move = Input(
        moveX: 1,
        moveY: 0,
        aim: 0,
        aimDist: 400,
        firing: false,
        roll: false,
        lob: false,
        refill: false,
      );
      while (elapsed < wallSeconds) {
        clock.advance(dtFrame, (dtFixed) {
          step(g, dtFixed, move);
        });
        elapsed += dtFrame;
      }
      return g;
    }

    test('fighter position matches across 30/60/120 FPS wall clock', () {
      const seed = 4242;
      final a = simAtFps(30, seed);
      final b = simAtFps(60, seed);
      final c = simAtFps(120, seed);
      final pa = myFighter(a);
      final pb = myFighter(b);
      final pc = myFighter(c);
      expect(pa.x, closeTo(pb.x, 1e-6));
      expect(pa.y, closeTo(pb.y, 1e-6));
      expect(pa.x, closeTo(pc.x, 1e-6));
      expect(pa.y, closeTo(pc.y, 1e-6));
    });
  });

  group('tag rush win', () {
    test('ends when tags reach target', () {
      final g = _seasideGame();
      g.phase = Phase.play;
      g.time = 5;
      final me = myFighter(g);
      me.tags = g.target;
      step(g, 1 / 60, Input.idle);
      expect(g.phase, Phase.over);
      expect(g.winner, isNotNull);
      expect(g.winner!.ids, contains(me.id));
    });
  });

  group('KO heal', () {
    test('restores 50% max HP to attacker', () {
      final g = _seasideGame(seed: 1);
      g.phase = Phase.play;
      g.time = 20;
      final atk = myFighter(g);
      final vic = g.fighters.firstWhere((f) => f.id != atk.id);
      atk.hp = 40;
      vic.hp = SHOT_DMG;
      vic.alive = true;
      hurtFighter(g, vic, atk, SHOT_DMG, 1, 0);
      expect(vic.alive, isFalse);
      expect(atk.hp, closeTo(90, 1e-9));
    });
  });

  group('unlimited paint', () {
    test('firing does not reduce paint meter', () {
      final g = _seasideGame(seed: 99);
      g.phase = Phase.play;
      g.time = 10;
      final me = myFighter(g);
      expect(me.paint, 100);
      const fire = Input(
        moveX: 0,
        moveY: 0,
        aim: 0,
        aimDist: 400,
        firing: true,
        roll: false,
        lob: false,
        refill: false,
      );
      for (var i = 0; i < 80; i++) {
        step(g, 1 / 60, fire);
      }
      expect(me.paint, 100);
      expect(me.shots, greaterThan(3));
    });
  });
}