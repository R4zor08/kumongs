import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:splatik/data/game_content.dart';
import 'package:splatik/game/engine/engine.dart';
import 'package:splatik/game/input/match_controls.dart';
import 'package:splatik/game/perf/perf.dart';
import 'package:splatik/game/render/arena_renderer.dart';
import 'package:splatik/game/splatik_game.dart';
import 'package:splatik/game/terrain/terrain.dart';

/// Phase 13 smoothness / pacing / input stress measurements (host CPU).
/// These are **not** device GPU FPS — see docs/PERFORMANCE.md.
void main() {
  setUp(() => clearTerrainCache());

  test('MatchHudSnapshot.visuallyEquals ignores float noise', () {
    final g = createGame(
      const CreateGameOptions(
        charId: CharId.mango,
        mapId: MapId.seasideMarket,
        mode: ModeId.tagRush,
        difficulty: Difficulty.standard,
        nickname: 'P',
      ),
    );
    final a = MatchHudSnapshot.from(g, fps: 60.1);
    final b = MatchHudSnapshot.from(g, fps: 60.4);
    expect(a.fps.round(), b.fps.round());
    expect(a.visuallyEquals(b), isTrue);
    final n = MatchHudNotifier()..publish(a);
    n.publish(b);
    expect(identical(n.value, a), isTrue);
    n.dispose();
  });

  test('FixedTimestep alpha stays in [0,1) across display rates', () {
    final clock = FixedTimestep(maxSteps: 5);
    for (final hz in [60.0, 90.0, 120.0, 144.0]) {
      clock.reset();
      clock.advance(1 / hz, (_) {});
      expect(clock.alpha, inInclusiveRange(0.0, 1.0));
    }
    // 120 Hz display → 0–1 sim steps per frame; gameplay speed still 60 Hz steps.
    clock.reset();
    var steps = 0;
    for (var i = 0; i < 120; i++) {
      clock.advance(1 / 120, (_) => steps++);
    }
    expect(steps, 60);
  });

  test('rapid roll/lob edges: one edge per sample, simultaneous move+aim', () {
    final c = MatchControls();
    c.touchMove = const Offset(0.7, 0.2);
    c.touchAim = 1.2;
    c.touchAiming = true;
    c.preferTouchUi = true;
    final cam = Camera2D();
    final view = const Size(1280, 720);

    final sw = Stopwatch()..start();
    var rolls = 0;
    var lobs = 0;
    // ~5 minutes at 60 Hz sampling with burst edges every frame.
    const frames = 5 * 60 * 60;
    for (var i = 0; i < frames; i++) {
      c.rollEdge = true;
      c.lobEdge = true;
      final input = c.sample(
        cam: cam,
        view: view,
        playerX: 400,
        playerY: 400,
        live: true,
      );
      expect(input.moveX, isNot(0));
      expect(input.aim, isNotNull);
      if (input.roll) rolls++;
      if (input.lob) lobs++;
      // Second sample without new edges must not re-fire.
      final held = c.sample(
        cam: cam,
        view: view,
        playerX: 400,
        playerY: 400,
        live: true,
      );
      expect(held.roll, isFalse);
      expect(held.lob, isFalse);
    }
    sw.stop();
    expect(rolls, frames);
    expect(lobs, frames);
    // Host CPU for 5 simulated minutes of sample+edge stress.
    // ignore: avoid_print
    print(
      'input_edge_stress frames=$frames rolls=$rolls '
      'wallMs=${sw.elapsedMilliseconds} '
      'avgUsPerFrame=${(sw.elapsedMicroseconds / frames).toStringAsFixed(2)}',
    );
    expect(sw.elapsedMilliseconds, lessThan(30000));
  });

  test('max activity sim soak: all maps × challenge, 10s each (honest timings)', () {
    final overall = PerfSampler();
    for (final mapId in MapId.values) {
      final g = createGame(
        CreateGameOptions(
          charId: CharId.mango,
          mapId: mapId,
          mode: ModeId.tagRush,
          difficulty: Difficulty.challenge,
          nickname: 'Soak',
          lite: false,
        ),
      );
      g.maxParticles = 96;
      g.maxFloaters = 24;
      // Reach play.
      for (var i = 0; i < 200; i++) {
        step(g, 1 / 60, Input.idle);
        if (g.phase == Phase.play) break;
      }
      final local = PerfSampler();
      final input = Input(
        moveX: 0.6,
        moveY: -0.3,
        aim: 0.4,
        aimDist: 120,
        firing: true,
        roll: false,
        lob: false,
        refill: false,
      );
      for (var i = 0; i < 600; i++) {
        // Periodic edges without breaking cooldowns (engine enforces CDs).
        final edged = Input(
          moveX: input.moveX,
          moveY: input.moveY,
          aim: input.aim,
          aimDist: input.aimDist,
          firing: true,
          roll: i % 45 == 0,
          lob: i % 90 == 0,
          refill: false,
        );
        final sw = Stopwatch()..start();
        step(g, 1 / 60, edged);
        sw.stop();
        final ms = sw.elapsedMicroseconds / 1000.0;
        local.recordMs(ms);
        overall.recordMs(ms);
      }
      final s = local.summarize();
      // ignore: avoid_print
      print(
        'p13_map=${mapId.name} n=${s.count} avg=${s.avgMs.toStringAsFixed(3)}ms '
        'p95=${s.p95Ms.toStringAsFixed(3)}ms p99=${s.p99Ms.toStringAsFixed(3)}ms '
        'max=${s.maxMs.toStringAsFixed(3)}ms particles=${g.particles.length}',
      );
      expect(s.p95Ms, lessThan(12), reason: '${mapId.name} sim p95');
    }
    final all = overall.summarize();
    // ignore: avoid_print
    print(
      'p13_all_maps n=${all.count} avg=${all.avgMs.toStringAsFixed(3)}ms '
      'p95=${all.p95Ms.toStringAsFixed(3)}ms p99=${all.p99Ms.toStringAsFixed(3)}ms '
      'max=${all.maxMs.toStringAsFixed(3)}ms',
    );
    expect(all.p95Ms, lessThan(12));
  });

  test('parseHex opaque cache returns identical Color instances', () {
    final a = parseHex('#FF529C');
    final b = parseHex('#FF529C');
    expect(identical(a, b), isTrue);
    final c = parseHex('#FF529C', alpha: 0.5);
    expect(identical(a, c), isFalse);
  });
}
