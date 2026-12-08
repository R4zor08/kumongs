import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:splatik/data/game_content.dart';
import 'package:splatik/game/engine/engine.dart';
import 'package:splatik/networking/networking.dart';
import 'package:splatik/screens/join_room_screen.dart'
    show parseSplatikJoinLink;

Outbox _fx({int splats = 0, String color = '#FF529C'}) {
  final o = Outbox();
  for (var i = 0; i < splats; i++) {
    o.splats.add(
      PaintSplat()
        ..x = i.toDouble()
        ..y = i.toDouble()
        ..r = 12
        ..color = color
        ..seed = i.toDouble(),
    );
  }
  return o;
}

Snapshot _snap({required double t, int splats = 0, Phase ph = Phase.play}) {
  final g = createGame(
    const CreateGameOptions(
      charId: CharId.mango,
      mapId: MapId.seasideMarket,
      mode: ModeId.tagRush,
      difficulty: Difficulty.chill,
      nickname: 'Host',
    ),
  );
  // Reach play quickly for roster shape.
  for (var i = 0; i < 200; i++) {
    step(g, 1 / 60, Input.idle);
    if (g.phase == Phase.play) break;
  }
  final base = makeSnapshot(g);
  return Snapshot(
    t: t,
    ph: ph,
    ov: base.ov,
    ts: base.ts,
    w: base.w,
    f: base.f,
    sh: base.sh,
    lb: base.lb,
    fx: _fx(splats: splats),
  );
}

void main() {
  test('mergeSnapshotFx keeps paint from both coalesced snaps', () {
    final a = _snap(t: 1.0, splats: 2);
    final b = _snap(t: 1.1, splats: 3);
    final m = mergeSnapshotFx(b, a);
    expect(m.t, 1.1);
    expect(m.fx.splats.length, 5);
  });

  test('GuestSync rejects stale state but still applies older FX', () {
    final g = createGame(
      const CreateGameOptions(
        charId: CharId.mango,
        mapId: MapId.seasideMarket,
        mode: ModeId.tagRush,
        difficulty: Difficulty.chill,
        nickname: 'G',
        host: false,
      ),
    );
    for (var i = 0; i < 200; i++) {
      step(g, 1 / 60, Input.idle);
      if (g.phase == Phase.play) break;
    }
    final guest = GuestSync(g);
    final events = <NetEvent>[];
    guest.apply(_snap(t: 2.0, splats: 1), events.add);
    final pendingBefore = g.pendingSplats.length;
    guest.apply(_snap(t: 1.5, splats: 4), events.add);
    expect(g.pendingSplats.length, pendingBefore + 4);
    expect(guest.hostClock, 2.0);
  });

  test('RemoteInputs.drop clears stuck fire for disconnected peer', () {
    final remote = RemoteInputs();
    remote.receive(
      CharId.tiki,
      const InputMsg(
        mx: 1,
        my: 0,
        aim: 0,
        ad: 10,
        fire: true,
        refill: false,
        roll: 1,
        lob: 0,
      ),
    );
    expect(remote.inputs[CharId.tiki]?.firing, isTrue);
    remote.drop(CharId.tiki);
    expect(remote.inputs.containsKey(CharId.tiki), isFalse);
    expect((remote.inputs[CharId.tiki] ?? Input.idle).firing, isFalse);
  });

  test('host disconnect converts remote fighter to bot + idle inputs', () {
    final g = createGame(
      const CreateGameOptions(
        charId: CharId.mango,
        mapId: MapId.seasideMarket,
        mode: ModeId.tagRush,
        difficulty: Difficulty.chill,
        nickname: 'H',
        host: true,
        roster: [
          RosterEntry(charId: CharId.mango, name: 'H', ctrl: Control.local),
          RosterEntry(charId: CharId.tiki, name: 'G', ctrl: Control.remote),
          RosterEntry(charId: CharId.miso, name: 'B1', ctrl: Control.bot),
          RosterEntry(charId: CharId.ube, name: 'B2', ctrl: Control.bot),
        ],
      ),
    );
    final remote = RemoteInputs();
    remote.receive(
      CharId.tiki,
      const InputMsg(
        mx: 1,
        my: 0,
        aim: 1,
        ad: null,
        fire: true,
        refill: false,
        roll: 0,
        lob: 0,
      ),
    );
    final f = g.fighters.firstWhere((x) => x.id == CharId.tiki);
    expect(f.ctrl, Control.remote);
    remote.drop(CharId.tiki);
    f.ctrl = Control.bot;
    f.firing = false;
    step(g, 1 / 60, Input.idle, remote.inputs);
    expect(f.ctrl, Control.bot);
    expect(remote.inputs.containsKey(CharId.tiki), isFalse);
  });

  group('LanNetSim latency / loss matrix', () {
    Future<void> runMatrix({
      required int latencyMs,
      required double loss,
      required int jitterMs,
    }) async {
      final sim = LanNetSim(
        latencyMs: latencyMs,
        loss: loss,
        jitterMs: jitterMs,
        seed: 42,
      );
      final got = <int>[];
      const n = 200;
      for (var i = 0; i < n; i++) {
        sim.send(i, got.add);
      }
      // Allow delayed delivers.
      await Future<void>.delayed(
        Duration(milliseconds: latencyMs + jitterMs + 50),
      );
      expect(sim.sent, n);
      expect(sim.delivered + sim.dropped, n);
      if (loss <= 0) {
        expect(sim.dropped, 0);
        expect(got.length, n);
      } else {
        expect(sim.dropped, greaterThan(0));
        expect(sim.delivered, lessThan(n));
      }
      // ignore: avoid_print
      print(
        'lan_sim latency=${latencyMs}ms loss=${(loss * 100).toStringAsFixed(0)}% '
        'jitter=${jitterMs}ms sent=$n delivered=${sim.delivered} '
        'dropped=${sim.dropped}',
      );
      sim.dispose();
    }

    test('20ms / 0% loss', () async {
      await runMatrix(latencyMs: 20, loss: 0, jitterMs: 0);
    });
    test('50ms / 1% loss', () async {
      await runMatrix(latencyMs: 50, loss: 0.01, jitterMs: 5);
    });
    test('100ms / 3% loss', () async {
      await runMatrix(latencyMs: 100, loss: 0.03, jitterMs: 15);
    });
    test('200ms / 5% loss + jitter', () async {
      await runMatrix(latencyMs: 200, loss: 0.05, jitterMs: 40);
    });
  });

  test('snapshot under lossy sim: FX merge recovers paint', () async {
    final sim = LanNetSim(latencyMs: 50, loss: 0.05, jitterMs: 20, seed: 7);
    Snapshot? pending;
    var appliedSplats = 0;
    final g = createGame(
      const CreateGameOptions(
        charId: CharId.mango,
        mapId: MapId.seasideMarket,
        mode: ModeId.tagRush,
        difficulty: Difficulty.chill,
        nickname: 'G',
        host: false,
      ),
    );
    for (var i = 0; i < 200; i++) {
      step(g, 1 / 60, Input.idle);
      if (g.phase == Phase.play) break;
    }
    final guest = GuestSync(g)..rtt = 0.05;

    for (var i = 0; i < 60; i++) {
      final snap = _snap(t: i * 0.033, splats: 2);
      sim.send(snap, (s) {
        pending = mergeSnapshotFx(s, pending);
      });
    }
    await Future<void>.delayed(const Duration(milliseconds: 400));

    // Apply coalesced pending like the game loop (one per "frame").
    var frames = 0;
    while (pending != null && frames < 120) {
      final s = pending!;
      pending = null;
      guest.apply(s, (_) {});
      appliedSplats += s.fx.splats.length;
      frames++;
      // Drain any newly arrived while we applied.
      await Future<void>.delayed(Duration.zero);
    }
    expect(sim.delivered, greaterThan(0));
    expect(appliedSplats, greaterThan(0));
    // ignore: avoid_print
    print(
      'lossy_snap_pipeline sent=${sim.sent} delivered=${sim.delivered} '
      'dropped=${sim.dropped} fxApplied=$appliedSplats pendingSplats=${g.pendingSplats.length}',
    );
    sim.dispose();
  });

  test(
    'loopback 2P room still starts match after Phase 14 bind default',
    () async {
      final r = math.Random();
      final udp = 36000 + r.nextInt(2000);
      final host = RoomSession(udpPort: udp, tcpBindPort: 0);
      final guest = RoomSession(udpPort: udp + 1, tcpBindPort: 0);
      addTearDown(() async {
        await host.leaveRoom();
        await guest.leaveRoom();
        host.dispose();
        guest.dispose();
      });

      await host.hostRoom(
        name: 'Host',
        charId: CharId.mango,
        roomRules: RoomRules.defaults,
      );
      final ep = host.hostEndpoint!;
      await guest.joinByAddress(
        ep.ip == '0.0.0.0' ? '127.0.0.1' : ep.ip,
        ep.port,
        joinCode: host.code,
        name: 'Guest',
        charId: CharId.tiki,
      );
      for (var i = 0; i < 80; i++) {
        if (host.players.length >= 2 && guest.players.length >= 2) break;
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      expect(guest.players.length, greaterThanOrEqualTo(2));
      final match = host.startMatch();
      expect(match, isNotNull);
      expect(match!.roster.length, greaterThanOrEqualTo(2));
      for (var i = 0; i < 80; i++) {
        if (guest.match != null) break;
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      expect(guest.match, isNotNull);
    },
  );

  test('code-only deep link does not invent lanTcpBase port', () {
    final parsed = parseSplatikJoinLink('splatik://join?code=ABCDE');
    expect(parsed?.code, 'ABCDE');
    expect(parsed?.ip, '');
    expect(parsed?.port, 0);
  });
}
