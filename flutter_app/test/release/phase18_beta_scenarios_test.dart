import 'dart:math' as math;
import 'dart:ui' show Offset, Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:splatik/core/build_info.dart';
import 'package:splatik/core/logging/diagnostic_journal.dart';
import 'package:splatik/data/game_content.dart';
import 'package:splatik/data/settings_store.dart';
import 'package:splatik/game/engine/engine.dart';
import 'package:splatik/game/input/match_controls.dart';
import 'package:splatik/game/render/arena_renderer.dart' show Camera2D;
import 'package:splatik/networking/room_session.dart';
import 'package:splatik/networking/room_types.dart';
import 'package:splatik/state/splatik_session.dart';

/// Automated coverage for Phase 18 beta scenarios (not a substitute for humans).
void main() {
  test('build label is versioned for packaging channel', () {
    // Phase 19 moved channel to rc; keep packaging assertions loose.
    expect(kAppVersionName, isNotEmpty);
    expect(kAppBuildNumber, greaterThan(0));
    expect(kAppChannel, anyOf('beta', 'rc', 'release'));
  });

  test('diagnostics export redacts email/ip and omits nickname', () {
    final j = DiagnosticJournal.instance;
    j.markStarted();
    j.logLine('E', 'fail user@example.com at 192.168.1.10 code=ABCD');
    j.route('/game');
    final report = j.exportReport(
      graphics: 'auto',
      muted: false,
      reducedMotion: false,
    );
    expect(report, contains(kAppVersionName));
    expect(report, contains('[redacted-email]'));
    expect(report, contains('[redacted-ip]'));
    expect(report, isNot(contains('user@example.com')));
    expect(report, isNot(contains('IslandAce')));
    expect(report.toLowerCase(), contains('privacy'));
  });

  test('solo all difficulties reach play without throw', () {
    for (final diff in Difficulty.values) {
      final g = createGame(
        CreateGameOptions(
          charId: CharId.mango,
          mapId: MapId.seasideMarket,
          mode: ModeId.tagRush,
          difficulty: diff,
          nickname: 'Beta',
          seed: 10 + diff.index,
          lite: true,
        ),
      );
      final clock = FixedTimestep();
      var wall = 0.0;
      while (wall < 4.0 && g.phase != Phase.over) {
        clock.advance(1 / 60, (dt) => step(g, dt, Input.idle));
        wall += 1 / 60;
      }
      expect(g.phase, anyOf(Phase.play, Phase.over, Phase.countdown));
    }
  });

  test('all characters × maps boot and step', () {
    for (final char in CharId.values) {
      for (final map in MapId.values) {
        final g = createGame(
          CreateGameOptions(
            charId: char,
            mapId: map,
            mode: ModeId.tagRush,
            difficulty: Difficulty.chill,
            nickname: 'Beta',
            seed: char.index * 20 + map.index,
            lite: true,
          ),
        );
        for (var i = 0; i < 30; i++) {
          step(g, 1 / 60, Input.idle);
        }
        expect(g.fighters, isNotEmpty);
        expect(g.map.id, map);
      }
    }
  });

  test('all four modes can end with a result', () {
    for (final mode in ModeId.values) {
      final g = createGame(
        CreateGameOptions(
          charId: CharId.tiki,
          mapId: MapId.barangayPlaza,
          mode: mode,
          difficulty: Difficulty.standard,
          nickname: 'Beta',
          seed: 70 + mode.index,
          lite: true,
        ),
      );
      g.phase = Phase.play;
      g.time = g.duration - 0.05;
      for (var i = 0; i < 20; i++) {
        step(g, 1 / 60, Input.idle);
        if (g.phase == Phase.over) break;
      }
      if (g.phase != Phase.over) {
        for (final f in g.fighters.skip(1)) {
          f.alive = false;
          f.eliminated = true;
        }
        g.time = g.duration + 1;
        for (var i = 0; i < 30; i++) {
          step(g, 1 / 60, Input.idle);
          if (g.phase == Phase.over) break;
        }
      }
      expect(g.phase, Phase.over, reason: 'mode ${mode.name}');
      final result = buildResult(g);
      expect(result.mode, mode);
      expect(result.winnerIds, isNotEmpty);
    }
  });

  test('cup tournament advances across rounds without double-count', () {
    final store = SettingsStore();
    final session = SplatikSession(settingsStore: store)
      ..setCompetition(Competition.cup);
    for (var round = 0; round < 3; round++) {
      session.matchKey = round + 1;
      final g = createGame(
        CreateGameOptions(
          charId: CharId.mango,
          mapId: MapId.values[round % MapId.values.length],
          mode: ModeId.tagRush,
          difficulty: Difficulty.chill,
          nickname: 'Cup',
          seed: 400 + round,
          lite: true,
        ),
      );
      g.phase = Phase.over;
      g.time = 30;
      g.winner = WinnerInfo(ids: [CharId.mango], label: 'MANGO');
      final result = buildResult(g);
      session.roundLabel = 'Round ${round + 1}';
      session.advanceCupFromResult(result);
      session.advanceCupFromResult(result); // idempotent
    }
    expect(session.cupRounds.length, 3);
    expect(SplatikSession.championOf(session.cupRounds), CharId.mango);
  });

  test('rapid simultaneous roll/lob/fire edges stay one-shot', () {
    final c = MatchControls();
    c.preferTouchUi = true;
    c.touchMove = const Offset(0.5, -0.4);
    c.touchAim = 0.8;
    c.touchAiming = true;
    final cam = Camera2D()
      ..x = 400
      ..y = 400;
    const view = Size(1280, 720);
    var rolls = 0;
    var lobs = 0;
    for (var i = 0; i < 120; i++) {
      c.rollEdge = true;
      c.lobEdge = true;
      final input = c.sample(
        cam: cam,
        view: view,
        playerX: 400,
        playerY: 400,
        live: true,
      );
      if (input.roll) rolls++;
      if (input.lob) lobs++;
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
    expect(rolls, 120);
    expect(lobs, 120);
  });

  test('repeated createGame restart loop (app restart / rematch pattern)', () {
    for (var i = 0; i < 25; i++) {
      final g = createGame(
        CreateGameOptions(
          charId: CharId.values[i % CharId.values.length],
          mapId: MapId.values[i % MapId.values.length],
          mode: ModeId.values[i % ModeId.values.length],
          difficulty: Difficulty.standard,
          nickname: 'Beta',
          seed: 300 + i,
          lite: true,
        ),
      );
      for (var f = 0; f < 45; f++) {
        step(g, 1 / 60, Input.idle);
      }
      g.shots.clear();
      g.particles.clear();
    }
  });

  test('room create/leave loop (host restart pattern)', () async {
    final r = math.Random(18);
    for (var cycle = 0; cycle < 6; cycle++) {
      final udp = 37000 + r.nextInt(1000) + cycle * 2;
      final host = RoomSession(udpPort: udp, tcpBindPort: 0);
      await host.hostRoom(
        name: 'BetaH$cycle',
        charId: CharId.mango,
        roomRules: RoomRules.defaults,
      );
      expect(host.status, NetStatus.open);
      expect(host.startMatch(), isNotNull);
      await host.leaveRoom();
      expect(host.status, NetStatus.idle);
      host.dispose();
    }
  }, timeout: const Timeout(Duration(minutes: 2)));
}
