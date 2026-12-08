import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:splatik/data/game_content.dart';
import 'package:splatik/data/ids.dart';
import 'package:splatik/game/engine/engine.dart';
import 'package:splatik/game/perf/perf.dart';
import 'package:splatik/game/render/arena_renderer.dart';
import 'package:splatik/game/terrain/terrain.dart';
import 'package:splatik/networking/room_session.dart';
import 'package:splatik/networking/room_types.dart';

/// Phase 15 long-session stability / rematch / resource soak harness.
///
/// Wall-clock multi-hour device soaks that cannot run in CI are reported as
/// **NOT RUN** in docs/PHASE15_STABILITY.md — this file covers accelerated
/// sim equivalents and automated rematch / room loops.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(clearTerrainCache);
  tearDown(clearTerrainCache);

  GameState fresh({
    CharId char = CharId.mango,
    MapId map = MapId.seasideMarket,
    ModeId mode = ModeId.tagRush,
    int seed = 1,
  }) {
    return createGame(
      CreateGameOptions(
        charId: char,
        mapId: map,
        mode: mode,
        difficulty: Difficulty.standard,
        nickname: 'Soak',
        seed: seed,
        lite: true,
      ),
    );
  }

  void advance(GameState g, double seconds, {Input? input}) {
    final clock = FixedTimestep();
    var wall = 0.0;
    final inp = input ?? Input.idle;
    while (wall < seconds) {
      clock.advance(1 / 60, (dt) => step(g, dt, inp));
      wall += 1 / 60;
    }
  }

  void rematchInto(GameState g, GameState next) {
    g.fighters
      ..clear()
      ..addAll(next.fighters);
    g.shots.clear();
    g.lobs.clear();
    g.particles.clear();
    g.floaters.clear();
    g.pendingSplats.clear();
    g.phase = next.phase;
    g.time = next.time;
    g.overAt = next.overAt;
    g.winner = null;
    g.shake = 0;
    g.events.clear();
  }

  test('label cache stays within hard cap under floater spam', () {
    final g = fresh();
    final renderer = ArenaRenderer(g.map)..bindPools(g.pools);
    renderer.debugFillLabelCache(400);
    expect(renderer.labelCacheSize, lessThanOrEqualTo(64));
    renderer.trimLabelCache();
    expect(renderer.labelCacheSize, 0);
    renderer.dispose();
  });

  test('paint compact keeps baked splat object count bounded', () {
    final g = fresh();
    final renderer = ArenaRenderer(g.map)..bindPools(g.pools);
    for (var i = 0; i < 600; i++) {
      g.pendingSplats.add(
        g.pools.takePaintSplat()
          ..x = 200 + (i % 50) * 10.0
          ..y = 200 + (i % 40) * 10.0
          ..r = 18
          ..color = '#33aaee'
          ..seed = i.toDouble(),
      );
      renderer.ingestSplats(g);
      // Rebuild periodically so compact can reclaim splat objects.
      if (i % 32 == 31) {
        renderer.debugRebuildPaintLayer();
      }
    }
    renderer.debugRebuildPaintLayer();
    expect(renderer.bakedSplatCount, lessThan(256));
    renderer.recycleBakedInto(g.pools);
    expect(renderer.bakedSplatCount, 0);
    renderer.dispose();
  });

  test('100 consecutive match restarts: terrain + entity lists stay clean', () {
    final sampler = PerfSampler(capacity: 128);
    var peakFighters = 0;
    var peakShots = 0;
    var peakParticles = 0;

    for (var i = 0; i < 100; i++) {
      final sw = Stopwatch()..start();
      clearTerrainCache();
      final map = MapId.values[i % MapId.values.length];
      final char = CharId.values[i % CharId.values.length];
      final mode = ModeId.values[i % ModeId.values.length];
      final g = fresh(char: char, map: map, mode: mode, seed: 50 + i);
      advance(g, 0.5);
      peakFighters = math.max(peakFighters, g.fighters.length);
      peakShots = math.max(peakShots, g.shots.length);
      peakParticles = math.max(peakParticles, g.particles.length);
      for (final s in g.shots) {
        g.pools.recycleShot(s);
      }
      g.shots.clear();
      for (final p in g.particles) {
        g.pools.recycleParticle(p);
      }
      g.particles.clear();
      for (final f in g.floaters) {
        g.pools.recycleFloater(f);
      }
      g.floaters.clear();
      g.pendingSplats.clear();
      expect((g.pools as EnginePools).paintFreeCount, lessThanOrEqualTo(512));
      sw.stop();
      sampler.recordStopwatch(sw);
    }
    clearTerrainCache();
    final s = sampler.summarize();
    // ignore: avoid_print
    print(
      'rematch_x100 avgMs=${s.avgMs.toStringAsFixed(2)} '
      'p95Ms=${s.p95Ms.toStringAsFixed(2)} maxMs=${s.maxMs.toStringAsFixed(2)} '
      'peakFighters=$peakFighters peakShots=$peakShots peakParticles=$peakParticles',
    );
    expect(peakFighters, lessThanOrEqualTo(4));
    expect(s.count, 100);
  });

  test('repeated map and character switching across modes', () {
    for (var i = 0; i < 48; i++) {
      clearTerrainCache();
      final g = fresh(
        char: CharId.values[i % CharId.values.length],
        map: MapId.values[i % MapId.values.length],
        mode: ModeId.values[i % ModeId.values.length],
        seed: 200 + i,
      );
      advance(g, 0.35);
      expect(g.fighters, isNotEmpty);
      expect(g.map.id, MapId.values[i % MapId.values.length]);
    }
    clearTerrainCache();
  });

  test('accelerated continuous play ~30 min sim @ 60 Hz (108k steps)', () {
    final g = fresh(seed: 15);
    final clock = FixedTimestep();
    final stepSampler = PerfSampler(capacity: 4096);
    const input = Input(
      moveX: 0.4,
      moveY: -0.2,
      aim: 1.1,
      firing: true,
      roll: false,
      lob: false,
      refill: false,
    );
    const frames = 30 * 60 * 60; // 30 minutes
    final wall = Stopwatch()..start();
    var framesDone = 0;
    var overResets = 0;
    final peaks = [0, 0, 0, 0];
    final midCheckAt = frames ~/ 2;
    var midShots = 0;

    for (var i = 0; i < frames; i++) {
      final sw = Stopwatch()..start();
      clock.advance(1 / 60, (dt) => step(g, dt, input));
      sw.stop();
      if (i % 32 == 0) stepSampler.recordStopwatch(sw);
      if (i % 120 == 0) {
        peaks[0] = math.max(peaks[0], g.shots.length);
        peaks[1] = math.max(peaks[1], g.particles.length);
        peaks[2] = math.max(peaks[2], g.floaters.length);
        peaks[3] = math.max(peaks[3], g.pendingSplats.length);
      }
      if (i == midCheckAt) midShots = g.shots.length;

      if (g.phase == Phase.over) {
        overResets++;
        rematchInto(g, fresh(seed: 15 + overResets));
        clock.reset();
      }
      framesDone++;
    }
    wall.stop();
    final s = stepSampler.summarize();
    // ignore: avoid_print
    print(
      'soak_30m_sim frames=$framesDone wallMs=${wall.elapsedMilliseconds} '
      'stepAvgUs=${(s.avgMs * 1000).toStringAsFixed(1)} '
      'stepP95Us=${(s.p95Ms * 1000).toStringAsFixed(1)} '
      'peaks shots=${peaks[0]} particles=${peaks[1]} floaters=${peaks[2]} '
      'pending=${peaks[3]} midShots=$midShots rematches=$overResets',
    );
    expect(framesDone, frames);
    expect(g.shots.length, lessThan(200));
    expect(g.particles.length, lessThanOrEqualTo(g.maxParticles + 8));
    expect(g.floaters.length, lessThanOrEqualTo(g.maxFloaters + 8));
  }, timeout: const Timeout(Duration(minutes: 8)));

  test('accelerated continuous play 2h-pattern block (30 min @ 60 Hz)', () {
    // Full wall-clock 2h device soak = NOT RUN. This block exercises the same
    // continuous rematch loop for another 30 simulated minutes.
    final g = fresh(seed: 42);
    final clock = FixedTimestep();
    const frames = 30 * 60 * 60;
    const input = Input(
      moveX: -0.3,
      moveY: 0.5,
      aim: 2.2,
      firing: true,
      roll: false,
      lob: false,
      refill: false,
    );
    final wall = Stopwatch()..start();
    var rematches = 0;
    for (var i = 0; i < frames; i++) {
      clock.advance(1 / 60, (dt) => step(g, dt, input));
      if (g.phase == Phase.over) {
        rematches++;
        rematchInto(g, fresh(seed: 42 + rematches));
        clock.reset();
      }
    }
    wall.stop();
    // ignore: avoid_print
    print(
      'soak_2h_pattern_block frames=$frames wallMs=${wall.elapsedMilliseconds} '
      'rematches=$rematches shots=${g.shots.length} particles=${g.particles.length}',
    );
    expect(g.shots.length, lessThan(200));
    expect(g.particles.length, lessThanOrEqualTo(g.maxParticles + 8));
  }, timeout: const Timeout(Duration(minutes: 8)));

  test('suspend / resume style clock reset does not duplicate catch-up', () {
    final g = fresh(seed: 9);
    final clock = FixedTimestep(maxSteps: 5);
    var steps = 0;
    for (var i = 0; i < 120; i++) {
      clock.advance(1 / 60, (dt) {
        steps++;
        step(g, dt, Input.idle);
      });
    }
    clock.reset();
    var hitchSteps = 0;
    clock.advance(1.0, (dt) {
      hitchSteps++;
      step(g, dt, Input.idle);
    });
    // After suspend-style reset, a 1s hitch must clamp — not run ~60 steps.
    expect(hitchSteps, lessThanOrEqualTo(5));
    expect(hitchSteps, greaterThan(0));
    expect(steps, 120);
  });

  test('repeated room hosting and joining (loopback)', () async {
    final r = math.Random(7);
    for (var cycle = 0; cycle < 12; cycle++) {
      final udp = 36000 + r.nextInt(1500) + cycle * 2;
      final host = RoomSession(udpPort: udp, tcpBindPort: 0);
      final guest = RoomSession(udpPort: udp + 1);
      await host.hostRoom(
        name: 'H$cycle',
        charId: CharId.mango,
        roomRules: RoomRules.defaults,
      );
      expect(host.status, NetStatus.open);
      final ep = host.hostEndpoint!;
      await guest.joinByAddress(
        ep.ip == '0.0.0.0' ? '127.0.0.1' : ep.ip,
        ep.port,
        joinCode: host.code,
        name: 'G$cycle',
        charId: CharId.tiki,
      );
      final end = DateTime.now().add(const Duration(seconds: 8));
      while (DateTime.now().isBefore(end) &&
          (host.players.length < 2 || guest.players.length < 2)) {
        await Future<void>.delayed(const Duration(milliseconds: 40));
      }
      expect(host.players.length, 2);
      expect(guest.players.length, 2);
      expect(host.startMatch(), isNotNull);
      await host.leaveRoom();
      await guest.leaveRoom();
      expect(host.status, NetStatus.idle);
      expect(guest.status, NetStatus.idle);
      host.dispose();
      guest.dispose();
    }
  }, timeout: const Timeout(Duration(minutes: 3)));
}
