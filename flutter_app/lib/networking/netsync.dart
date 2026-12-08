/// LAN match sync: host snapshots, guest prediction (`netsync.ts`).
library;

import 'dart:math' as math;

import '../data/ids.dart';
import '../data/models.dart' show TeamScore;
import '../game/engine/engine.dart';
import 'lan_constants.dart';

export 'lan_constants.dart' show snapHz;

const _fKeys = [
  'x',
  'y',
  'vx',
  'vy',
  'aim',
  'face',
  'hp',
  'paint',
  'respawnAt',
  'rollUntil',
  'rollCdUntil',
  'rollDir',
  'fireCdUntil',
  'lobCdUntil',
  'lastShotAt',
  'hitFlashUntil',
  'shieldUntil',
  'hitAt',
  'koAt',
  'spawnedAt',
  'lastLobAt',
  'tags',
  'splats',
  'shots',
  'hits',
  'kos',
];

const _ownPredicted = {
  'x',
  'y',
  'vx',
  'vy',
  'aim',
  'face',
  'rollUntil',
  'rollDir',
};

double _r1(double v) => (v * 10).round() / 10;

double _r3(double v) => (v * 1000).round() / 1000;

double _monoMs() => DateTime.now().microsecondsSinceEpoch / 1000;

class Snapshot {
  Snapshot({
    required this.t,
    required this.ph,
    required this.ov,
    required this.ts,
    required this.w,
    required this.f,
    required this.sh,
    required this.lb,
    required this.fx,
  });

  final double t;
  final Phase ph;
  final double ov;
  final TeamScore ts;
  final WinnerInfo? w;
  final List<List<dynamic>> f;
  final List<List<double>> sh;
  final List<List<double>> lb;
  final Outbox fx;
}

class InputMsg {
  const InputMsg({
    required this.mx,
    required this.my,
    required this.aim,
    required this.ad,
    required this.fire,
    required this.refill,
    required this.roll,
    required this.lob,
  });

  final double mx;
  final double my;
  final double? aim;
  final double? ad;
  final bool fire;
  final bool refill;
  final int roll;
  final int lob;
}

PaintSplat _roundSplat(PaintSplat s) {
  s.x = _r1(s.x);
  s.y = _r1(s.y);
  s.seed = _r3(s.seed);
  return s;
}

int _fighterIndex(GameState g, CharId id) =>
    g.fighters.indexWhere((f) => f.id == id);

Snapshot makeSnapshot(GameState g) {
  final fx = g.outbox ?? Outbox();
  final snap = Snapshot(
    t: _r3(g.time),
    ph: g.phase,
    ov: _r3(g.overAt),
    ts: TeamScore(sun: g.teamScore.sun, surf: g.teamScore.surf),
    w: g.winner,
    f: g.fighters.map((f) {
      final vals = _fKeys.map((k) {
        final v = _fighterField(f, k);
        if (k == 'aim' || k == 'rollDir') return _r3(v);
        if (k == 'x' || k == 'y' || k == 'vx' || k == 'vy' || k == 'paint') {
          return _r1(v);
        }
        return v;
      }).toList();
      final flags =
          (f.alive ? 1 : 0) |
          (f.eliminated ? 2 : 0) |
          (f.refilling ? 4 : 0) |
          (f.firing ? 8 : 0);
      return <dynamic>[vals, flags];
    }).toList(),
    sh: g.shots
        .map(
          (s) => [
            s.id.toDouble(),
            _r1(s.x),
            _r1(s.y),
            _r1(s.vx),
            _r1(s.vy),
            _fighterIndex(g, s.owner).toDouble(),
            _r1(s.dist),
            s.max,
          ],
        )
        .toList(),
    lb: g.lobs
        .map(
          (l) => [
            l.id.toDouble(),
            _r1(l.x0),
            _r1(l.y0),
            _r1(l.x1),
            _r1(l.y1),
            _r3(l.t),
            _r3(l.dur),
            _fighterIndex(g, l.owner).toDouble(),
          ],
        )
        .toList(),
    fx: Outbox()
      ..splats.addAll(fx.splats.map(_roundSplat))
      ..bursts.addAll(fx.bursts)
      ..floaters.addAll(fx.floaters)
      ..events.addAll(fx.events),
  );
  if (g.outbox != null) {
    // Leave splat instances for the Snapshot/JSON encode that follows immediately;
    // clearing the outbox lists drops host-side ownership without pool reuse races.
    g.outbox!.splats.clear();
    g.outbox!.bursts.clear();
    g.outbox!.floaters.clear();
    g.outbox!.events.clear();
  }
  return snap;
}

/// Merge delta FX from [older] into [newer] so coalesced/dropped snaps do not
/// lose paint/bursts/floaters (Phase 14). Fighter/shot/lob state comes from [newer].
Snapshot mergeSnapshotFx(Snapshot newer, Snapshot? older) {
  if (older == null) return newer;
  // Prefer higher host time; still merge FX from the discarded sibling.
  final Snapshot keep;
  final Snapshot drop;
  if (newer.t >= older.t) {
    keep = newer;
    drop = older;
  } else {
    keep = older;
    drop = newer;
  }
  final fx = Outbox()
    ..splats.addAll(drop.fx.splats)
    ..splats.addAll(keep.fx.splats)
    ..bursts.addAll(drop.fx.bursts)
    ..bursts.addAll(keep.fx.bursts)
    ..floaters.addAll(drop.fx.floaters)
    ..floaters.addAll(keep.fx.floaters)
    ..events.addAll(drop.fx.events)
    ..events.addAll(keep.fx.events);
  return Snapshot(
    t: keep.t,
    ph: keep.ph,
    ov: keep.ov,
    ts: keep.ts,
    w: keep.w,
    f: keep.f,
    sh: keep.sh,
    lb: keep.lb,
    fx: fx,
  );
}

double _fighterField(Fighter f, String k) {
  switch (k) {
    case 'x':
      return f.x;
    case 'y':
      return f.y;
    case 'vx':
      return f.vx;
    case 'vy':
      return f.vy;
    case 'aim':
      return f.aim;
    case 'face':
      return f.face.toDouble();
    case 'hp':
      return f.hp;
    case 'paint':
      return f.paint;
    case 'respawnAt':
      return f.respawnAt;
    case 'rollUntil':
      return f.rollUntil;
    case 'rollCdUntil':
      return f.rollCdUntil;
    case 'rollDir':
      return f.rollDir;
    case 'fireCdUntil':
      return f.fireCdUntil;
    case 'lobCdUntil':
      return f.lobCdUntil;
    case 'lastShotAt':
      return f.lastShotAt;
    case 'hitFlashUntil':
      return f.hitFlashUntil;
    case 'shieldUntil':
      return f.shieldUntil;
    case 'hitAt':
      return f.hitAt;
    case 'koAt':
      return f.koAt;
    case 'spawnedAt':
      return f.spawnedAt;
    case 'lastLobAt':
      return f.lastLobAt;
    case 'tags':
      return f.tags.toDouble();
    case 'splats':
      return f.splats.toDouble();
    case 'shots':
      return f.shots.toDouble();
    case 'hits':
      return f.hits.toDouble();
    case 'kos':
      return f.kos.toDouble();
    default:
      return 0;
  }
}

void _setField(Fighter f, String k, double v) {
  switch (k) {
    case 'face':
      f.face = v.round();
    case 'hp':
      f.hp = v;
    case 'paint':
      f.paint = v;
    case 'respawnAt':
      f.respawnAt = v;
    case 'rollUntil':
      f.rollUntil = v;
    case 'rollCdUntil':
      f.rollCdUntil = v;
    case 'rollDir':
      f.rollDir = v;
    case 'fireCdUntil':
      f.fireCdUntil = v;
    case 'lobCdUntil':
      f.lobCdUntil = v;
    case 'lastShotAt':
      f.lastShotAt = v;
    case 'hitFlashUntil':
      f.hitFlashUntil = v;
    case 'shieldUntil':
      f.shieldUntil = v;
    case 'hitAt':
      f.hitAt = v;
    case 'koAt':
      f.koAt = v;
    case 'spawnedAt':
      f.spawnedAt = v;
    case 'lastLobAt':
      f.lastLobAt = v;
    case 'tags':
      f.tags = v.round();
    case 'splats':
      f.splats = v.round();
    case 'shots':
      f.shots = v.round();
    case 'hits':
      f.hits = v.round();
    case 'kos':
      f.kos = v.round();
    default:
      break;
  }
}

class _TapCounters {
  int roll = 0;
  int lob = 0;
}

double _clampUnit(double v) => math.max(-1, math.min(1, v.isNaN ? 0 : v));

class RemoteInputs {
  final Map<CharId, Input> inputs = {};
  final Map<CharId, _TapCounters> _seen = {};

  void receive(CharId id, InputMsg m) {
    final counters = _seen.putIfAbsent(id, _TapCounters.new);
    final prev = inputs[id];
    inputs[id] = Input(
      moveX: _clampUnit(m.mx),
      moveY: _clampUnit(m.my),
      aim: m.aim,
      aimDist: m.ad,
      firing: m.fire,
      refill: m.refill,
      roll: (prev?.roll ?? false) || m.roll > counters.roll,
      lob: (prev?.lob ?? false) || m.lob > counters.lob,
    );
    counters.roll = math.max(counters.roll, m.roll);
    counters.lob = math.max(counters.lob, m.lob);
  }

  void consumed() {
    for (final entry in inputs.entries.toList()) {
      final i = entry.value;
      inputs[entry.key] = Input(
        moveX: i.moveX,
        moveY: i.moveY,
        aim: i.aim,
        aimDist: i.aimDist,
        firing: i.firing,
        refill: i.refill,
        roll: false,
        lob: false,
      );
    }
  }

  void drop(CharId id) {
    inputs.remove(id);
    _seen.remove(id);
  }
}

class _Target {
  _Target({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
  });

  double x;
  double y;
  double vx;
  double vy;
}

class GuestSync {
  GuestSync(this.g);

  final GameState g;
  final List<_Target?> _targets = [];
  double _recvAt = 0;
  double _hostTime = 0;
  double _lastAppliedT = double.negativeInfinity;
  bool started = false;
  double rtt = 0.03;
  final _seq = _TapCounters();

  InputMsg input(Input i, {required bool rolled, required bool lobbed}) {
    if (rolled) _seq.roll++;
    if (lobbed) _seq.lob++;
    return InputMsg(
      mx: _r3(i.moveX),
      my: _r3(i.moveY),
      aim: i.aim == null ? null : _r3(i.aim!),
      ad: i.aimDist == null ? null : _r1(i.aimDist!),
      fire: i.firing,
      refill: i.refill,
      roll: _seq.roll,
      lob: _seq.lob,
    );
  }

  void apply(Snapshot s, void Function(NetEvent e) onEvent) {
    // Reject stale / reordered snapshots (TCP usually ordered; coalescing + sim need this).
    if (started && s.t + 1e-4 < _lastAppliedT) {
      // Still apply FX deltas so paint is not lost from an older sibling merge.
      for (final sp in s.fx.splats) {
        g.pendingSplats.add(sp);
      }
      for (final b in s.fx.bursts) {
        if (!g.lite || b.n <= 10) {
          burst(g, b.x, b.y, b.color, g.lite ? (b.n / 2).ceil() : b.n, b.speed);
        }
      }
      for (final fl in s.fx.floaters) {
        g.floaters.add(
          g.pools.takeFloater()
            ..x = fl.x
            ..y = fl.y
            ..text = fl.text
            ..color = fl.color
            ..life = fl.life,
        );
      }
      for (final e in s.fx.events) {
        onEvent(e);
      }
      return;
    }
    started = true;
    _recvAt = _monoMs();
    _hostTime = s.t;
    _lastAppliedT = s.t;
    final lead = rtt / 2;
    if ((g.time - (s.t + lead)).abs() > 0.25) {
      // Gradual clock pull instead of hard jump when possible.
      final target = s.t + lead;
      final err = target - g.time;
      if (err.abs() > 0.6) {
        g.time = target;
      } else {
        g.time += err * 0.35;
      }
    }
    g.phase = s.ph;
    g.overAt = s.ov;
    g.teamScore = TeamScore(sun: s.ts.sun, surf: s.ts.surf);
    g.winner = s.w;

    for (var i = 0; i < s.f.length; i++) {
      final row = s.f[i];
      if (row.length < 2) continue;
      final vals = (row[0] as List)
          .cast<num>()
          .map((e) => e.toDouble())
          .toList();
      final flags = (row[1] as num).toInt();
      if (i >= g.fighters.length) continue;
      final f = g.fighters[i];
      final wasAlive = f.alive;
      for (var j = 0; j < _fKeys.length && j < vals.length; j++) {
        final k = _fKeys[j];
        if (f.isPlayer && _ownPredicted.contains(k)) continue;
        if (k == 'x' || k == 'y' || k == 'vx' || k == 'vy') continue;
        _setField(f, k, vals[j]);
      }
      f.alive = flags & 1 != 0;
      f.eliminated = flags & 2 != 0;
      f.refilling = flags & 4 != 0;
      if (!f.isPlayer) f.firing = flags & 8 != 0;
      final tgt = _Target(x: vals[0], y: vals[1], vx: vals[2], vy: vals[3]);
      while (_targets.length <= i) {
        _targets.add(null);
      }
      _targets[i] = tgt;
      if (f.alive != wasAlive ||
          (!f.isPlayer &&
              math.sqrt(math.pow(f.x - tgt.x, 2) + math.pow(f.y - tgt.y, 2)) >
                  lanHardSnapRemotePx)) {
        f.x = tgt.x;
        f.y = tgt.y;
        f.vx = tgt.vx;
        f.vy = tgt.vy;
      }
      if (!f.isPlayer) {
        f.aim = vals[4];
        f.face = vals[5].round();
        f.rollUntil = vals[9];
        f.rollDir = vals[11];
      }
    }

    final age = lead;
    Fighter byIdx(int n) =>
        n >= 0 && n < g.fighters.length ? g.fighters[n] : g.fighters.first;
    final shots = {for (final x in g.shots) x.id: x};
    final nextShots = <Shot>[];
    final keptShotIds = <int>{};
    for (final row in s.sh) {
      final id = row[0].round();
      keptShotIds.add(id);
      final have = shots[id];
      if (have != null) {
        nextShots.add(have);
        continue;
      }
      final o = row[5].round();
      final fighter = byIdx(o);
      nextShots.add(
        g.pools.takeShot()
          ..id = id
          ..x = row[1] + row[3] * age
          ..y = row[2] + row[4] * age
          ..vx = row[3]
          ..vy = row[4]
          ..owner = fighter.id
          ..team = fighter.team
          ..color = fighter.color
          ..dist = row[6]
          ..max = row[7],
      );
    }
    for (final old in shots.values) {
      if (!keptShotIds.contains(old.id)) g.pools.recycleShot(old);
    }
    g.shots = nextShots;

    final lobs = {for (final x in g.lobs) x.id: x};
    final nextLobs = <Lob>[];
    final keptLobIds = <int>{};
    for (final row in s.lb) {
      final id = row[0].round();
      keptLobIds.add(id);
      final have = lobs[id];
      if (have != null) {
        nextLobs.add(have);
        continue;
      }
      final o = row[7].round();
      final fighter = byIdx(o);
      nextLobs.add(
        g.pools.takeLob()
          ..id = id
          ..x0 = row[1]
          ..y0 = row[2]
          ..x1 = row[3]
          ..y1 = row[4]
          ..t = row[5]
          ..dur = row[6]
          ..owner = fighter.id
          ..team = fighter.team
          ..color = fighter.color,
      );
    }
    for (final old in lobs.values) {
      if (!keptLobIds.contains(old.id)) g.pools.recycleLob(old);
    }
    g.lobs = nextLobs;

    for (final sp in s.fx.splats) {
      g.pendingSplats.add(sp);
    }
    for (final b in s.fx.bursts) {
      if (!g.lite || b.n <= 10) {
        burst(g, b.x, b.y, b.color, g.lite ? (b.n / 2).ceil() : b.n, b.speed);
      }
    }
    for (final fl in s.fx.floaters) {
      g.floaters.add(
        g.pools.takeFloater()
          ..x = fl.x
          ..y = fl.y
          ..text = fl.text
          ..color = fl.color
          ..life = fl.life,
      );
    }
    for (final e in s.fx.events) {
      onEvent(e);
    }
  }

  void frame(double dt, Fighter me, Input input) {
    g.time += dt;
    g.shake = math.max(0, g.shake - dt * 30);
    if (g.phase == Phase.countdown && g.time >= 0) g.phase = Phase.play;
    final age = math.min(0.15, (_monoMs() - _recvAt) / 1000 + rtt / 2);

    for (var i = 0; i < g.fighters.length; i++) {
      final f = g.fighters[i];
      final tgt = i < _targets.length ? _targets[i] : null;
      if (f == me) {
        if (!f.alive) continue;
        var it = playerIntent(f, input);
        final rooted =
            g.phase != Phase.play || g.time - f.spawnedAt < RESPAWN_ROOT;
        if (rooted) {
          it = Intent(
            mx: 0,
            my: 0,
            aim: it.aim,
            fire: false,
            roll: false,
            lob: false,
            refill: false,
            lobX: it.lobX,
            lobY: it.lobY,
          );
        }
        moveFighter(g, f, it, dt);
        if (tgt != null) {
          final ex = tgt.x + tgt.vx * age;
          final ey = tgt.y + tgt.vy * age;
          final err = math.sqrt(math.pow(ex - f.x, 2) + math.pow(ey - f.y, 2));
          if (err > lanHardSnapLocalPx) {
            f.x = ex;
            f.y = ey;
            f.vx = tgt.vx;
            f.vy = tgt.vy;
          } else if (err > lanSoftCorrectPx) {
            final k = math.min(1, dt * 5);
            f.x += (ex - f.x) * k;
            f.y += (ey - f.y) * k;
            f.vx += (tgt.vx - f.vx) * k;
            f.vy += (tgt.vy - f.vy) * k;
          }
        }
        continue;
      }
      if (tgt == null) continue;
      final ex = tgt.x + tgt.vx * age;
      final ey = tgt.y + tgt.vy * age;
      final k = math.min(1, dt * 18);
      final px = f.x;
      final py = f.y;
      f.x += (ex - f.x) * k;
      f.y += (ey - f.y) * k;
      f.vx += (tgt.vx - f.vx) * k;
      f.vy += (tgt.vy - f.vy) * k;
      f.walk += math.sqrt(math.pow(f.x - px, 2) + math.pow(f.y - py, 2));
    }

    var sw = 0;
    final shotsLive = g.shots;
    for (var i = 0; i < shotsLive.length; i++) {
      final shot = shotsLive[i];
      shot.x += shot.vx * dt;
      shot.y += shot.vy * dt;
      shot.dist += math.sqrt(shot.vx * shot.vx + shot.vy * shot.vy) * dt;
      if (shot.dist < shot.max + 40) {
        shotsLive[sw++] = shot;
      } else {
        g.pools.recycleShot(shot);
      }
    }
    shotsLive.length = sw;
    for (final lob in g.lobs) {
      lob.t = math.min(1, lob.t + dt / lob.dur);
    }
    updateFx(g, dt);
  }

  double silence() => started ? (_monoMs() - _recvAt) / 1000 : 0;

  /// Refresh receive clock after app resume so brief background does not
  /// falsely trip the LAN silence disconnect (Phase 17).
  void noteActivity() {
    _recvAt = _monoMs();
  }

  double get hostClock => _hostTime;
}
