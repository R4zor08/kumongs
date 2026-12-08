import 'package:flutter_test/flutter_test.dart';
import 'package:splatik/data/game_content.dart';
import 'package:splatik/game/engine/engine.dart';
import 'package:splatik/game/perf/perf.dart';
import 'package:splatik/game/terrain/terrain.dart';

void main() {
  setUp(() => clearTerrainCache());

  test('GraphicsQuality presets wire lite and particle caps', () {
    expect(GraphicsQuality.high.lite, isFalse);
    expect(GraphicsQuality.battery.lite, isTrue);
    expect(
      GraphicsQuality.battery.maxParticles < GraphicsQuality.high.maxParticles,
      isTrue,
    );
    expect(
      GraphicsQuality.resolve(GraphicsPreset.balanced).tier,
      GraphicsPreset.balanced,
    );
  });

  test('AutoGraphicsController steps down under sustained low FPS', () {
    final auto = AutoGraphicsController(enabled: true)
      ..reset(GraphicsQuality.high);
    // 2s of ~40 FPS reports (0.5s chunks)
    for (var i = 0; i < 4; i++) {
      auto.tick(fps: 40, dt: 0.5);
    }
    expect(auto.current.rank, lessThan(GraphicsQuality.high.rank));
  });

  test('FixedTimestep respects maxSteps catch-up cap', () {
    var steps = 0;
    final clock = FixedTimestep(maxSteps: 3);
    clock.advance(1.0, (_) => steps++);
    expect(steps, 3);
  });

  test('particle budget trims without crashing updateFx', () {
    final g = createGame(
      const CreateGameOptions(
        charId: CharId.mango,
        mapId: MapId.seasideMarket,
        mode: ModeId.tagRush,
        difficulty: Difficulty.standard,
        nickname: 'P',
        lite: true,
      ),
    );
    g.maxParticles = 8;
    for (var i = 0; i < 40; i++) {
      burst(g, 100, 100, '#FF0000', 4, 200);
    }
    expect(g.particles.length, greaterThan(8));
    updateFx(g, 1 / 60);
    expect(g.particles.length, lessThanOrEqualTo(8));
  });

  test('findPath workspace reuse returns stable paths', () {
    final map = mapById(MapId.seasideMarket);
    final t = buildTerrain(map);
    final a = findPath(t, 200, 200, 800, 600);
    final b = findPath(t, 200, 200, 800, 600);
    expect(a, isNotNull);
    expect(b, isNotNull);
    expect(a!.length, b!.length);
    expect(a.first.x, closeTo(b.first.x, 0.01));
    expect(a.last.x, closeTo(b.last.x, 0.01));
  });

  test('sim step timing sample across maps (honest local timings)', () {
    final results = <String, PerfSample>{};
    for (final mapId in MapId.values) {
      final g = createGame(
        CreateGameOptions(
          charId: CharId.mango,
          mapId: mapId,
          mode: ModeId.tagRush,
          difficulty: Difficulty.challenge,
          nickname: 'Bench',
          lite: false,
        ),
      );
      g.time = 0;
      g.phase = Phase.play;
      final input = Input(
        moveX: 1,
        moveY: 0,
        aim: 0.2,
        aimDist: 1,
        firing: true,
        roll: false,
        lob: false,
        refill: false,
      );
      // Warm-up
      for (var i = 0; i < 30; i++) {
        step(g, 1 / 60, input, null);
      }
      final sample = measureIterations(
        iterations: 180,
        body: () => step(g, 1 / 60, input, null),
      );
      results[mapId.name] = sample;
      // Soft guard: a single 1/60 step should stay well under a frame on CI hosts.
      // This is NOT a device FPS claim — only a sim-CPU smoke check.
      expect(sample.p95Ms, lessThan(12.0), reason: mapId.name);
    }
    // Print for PERFORMANCE.md capture when running with --reporter expanded.
    for (final e in results.entries) {
      // ignore: avoid_print
      print(
        'map=${e.key} n=${e.value.count} avg=${e.value.avgMs.toStringAsFixed(3)}ms '
        'p95=${e.value.p95Ms.toStringAsFixed(3)}ms p99=${e.value.p99Ms.toStringAsFixed(3)}ms '
        'max=${e.value.maxMs.toStringAsFixed(3)}ms',
      );
    }
  });

  test('30 consecutive short matches dispose cleanly', () {
    for (var i = 0; i < 30; i++) {
      final g = createGame(
        CreateGameOptions(
          charId: CharId.values[i % CharId.values.length],
          mapId: MapId.values[i % MapId.values.length],
          mode: ModeId.values[i % ModeId.values.length],
          difficulty: Difficulty.standard,
          nickname: 'Loop$i',
          lite: i.isOdd,
        ),
      );
      g.time = 0;
      g.phase = Phase.play;
      final input = Input(
        moveX: 0.5,
        moveY: -0.2,
        aim: 1,
        aimDist: 1,
        firing: i.isEven,
        roll: false,
        lob: false,
        refill: false,
      );
      for (var s = 0; s < 90; s++) {
        step(g, 1 / 60, input, null);
      }
      g.particles.clear();
      g.shots.clear();
      g.lobs.clear();
      g.floaters.clear();
      g.pendingSplats.clear();
    }
    // Terrain cache should still serve repeated maps.
    expect(buildTerrain(mapById(MapId.seasideMarket)), isNotNull);
  });
}
