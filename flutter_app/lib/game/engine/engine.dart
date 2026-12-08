/// SPLATIK match simulation.
/// Port of `gRU3roHWgVfMrcrvkhRAxb.frame/components/engine.ts`.
library;

export 'bots.dart';
export 'fixed_timestep.dart';
export 'geo.dart';
export 'pools.dart';
export 'types.dart';

import 'dart:math' as math;

import '../../data/game_content.dart';
import '../terrain/terrain.dart';
import 'bots.dart';
import 'geo.dart';
import 'pools.dart';
import 'types.dart';

class _DartRandomSource implements RandomSource {
  _DartRandomSource([int? seed]) : _rng = math.Random(seed);

  final math.Random _rng;

  @override
  double nextDouble() => _rng.nextDouble();
}

class CreateGameOptions {
  const CreateGameOptions({
    required this.charId,
    required this.mapId,
    required this.mode,
    required this.difficulty,
    required this.nickname,
    this.lite = false,
    this.roster,
    this.host = false,
    this.random,
    this.seed,
  });

  final CharId charId;
  final MapId mapId;
  final ModeId mode;
  final Difficulty difficulty;
  final String nickname;
  final bool lite;
  final List<RosterEntry>? roster;
  final bool host;
  final RandomSource? random;
  final int? seed;
}

String colorToHex(int argb) {
  final rgb = argb & 0xFFFFFF;
  return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
}

GameState createGame(CreateGameOptions opts) {
  final map = mapById(opts.mapId);
  final terrain = buildTerrain(map);
  final spawns = terrain.spawns;
  final mode = modeById(opts.mode);
  final entries = opts.roster ??
      [
        RosterEntry(charId: opts.charId, name: opts.nickname, ctrl: Control.local),
        ...characters
            .where((c) => c.id != opts.charId)
            .map(
              (c) => RosterEntry(charId: c.id, name: c.name, ctrl: Control.bot),
            ),
      ];
  final skill = skillByDifficulty[opts.difficulty]!;
  final fighters = <Fighter>[];
  for (var i = 0; i < entries.length; i++) {
    final e = entries[i];
    final c = charById(e.charId);
    final sp = spawns[i % spawns.length];
    final team = opts.mode == ModeId.duoDash
        ? (i == 0 || i == 3 ? Team.sun : Team.surf)
        : null;
    fighters.add(
      Fighter(
        id: c.id,
        isPlayer: e.ctrl == Control.local,
        ctrl: e.ctrl,
        name: e.name,
        color: colorToHex(c.color.toARGB32()),
        dark: colorToHex(c.dark.toARGB32()),
        light: colorToHex(c.light.toARGB32()),
        team: team,
        spawn: i,
        x: sp.x,
        y: sp.y,
        vx: 0,
        vy: 0,
        aim: sp.x < W / 2 ? 0 : math.pi,
        walk: 0,
        face: sp.x < W / 2 ? 1 : -1,
        hp: c.stats.health,
        maxHp: c.stats.health,
        paint: 100,
        alive: true,
        respawnAt: 0,
        eliminated: false,
        rollUntil: 0,
        rollCdUntil: 0,
        rollDir: 0,
        fireCdUntil: 0,
        lobCdUntil: 0,
        lastShotAt: -9,
        refilling: false,
        hitFlashUntil: 0,
        shieldUntil: 0,
        hitAt: -9,
        koAt: -9,
        spawnedAt: -99,
        lastLobAt: -9,
        firing: false,
        speed: c.stats.speed * (e.ctrl == Control.bot ? skill.speed : 1),
        range: c.stats.range,
        fireRate: c.stats.fireRate,
        tags: 0,
        splats: 0,
        shots: 0,
        hits: 0,
        kos: 0,
        ai: FighterAi(
          tx: sp.x,
          ty: sp.y,
          target: null,
          strafe: i.isOdd ? 1 : -1,
          nextThink: 0,
          aimErr: 0,
          firing: false,
          refill: false,
          stuck: 0,
        ),
      ),
    );
  }

  final pools = EnginePools();
  final rng = opts.random ?? _DartRandomSource(opts.seed);

  return GameState(
    map: map,
    terrain: terrain,
    mode: opts.mode,
    difficulty: opts.difficulty,
    fighters: fighters,
    shots: [],
    lobs: [],
    particles: [],
    floaters: [],
    pendingSplats: [],
    time: -COUNTDOWN,
    duration: opts.mode == ModeId.lastSplash ? 120 : 150,
    phase: Phase.countdown,
    overAt: 0,
    target: mode.target,
    teamScore: TeamScore(sun: 0, surf: 0),
    winner: null,
    shake: 0,
    events: [],
    lite: opts.lite,
    outbox: opts.host ? Outbox() : null,
    seq: 0,
    random: rng,
    pools: pools,
  );
}

Fighter myFighter(GameState g) =>
    g.fighters.firstWhere((f) => f.isPlayer, orElse: () => g.fighters.first);

int countdownValue(GameState g) => g.time < 0 ? (-g.time - 0.4).ceil() : -1;

double timeLeft(GameState g) =>
    math.max(0, g.duration - math.max(0, g.time));

Fighter _fighterById(GameState g, CharId id) =>
    g.fighters.firstWhere((f) => f.id == id);

void _emit(GameState g, Fighter? f, GameEvent e, {CharId? victim}) {
  if (f == null || f.isPlayer) g.events.add(e);
  g.outbox?.events.add(NetEvent(id: f?.id, e: e, victim: victim));
}

void step(
  GameState g,
  double dt,
  Input input, [
  Map<CharId, Input>? remote,
]) {
  g.pathBudget = pathFindBudgetPerStep;
  g.time += dt;
  g.shake = math.max(0, g.shake - dt * 30);
  if (g.phase == Phase.countdown && g.time >= 0) g.phase = Phase.play;
  final live = g.phase == Phase.play;

  for (final f in g.fighters) {
    if (!f.alive) {
      if (!f.eliminated && g.time >= f.respawnAt && live) {
        _respawn(g, f);
      }
      continue;
    }
    var intent = f.ctrl == Control.bot
        ? botIntent(g, f)
        : playerIntent(
            f,
            f.ctrl == Control.local ? input : (remote?[f.id] ?? Input.idle),
          );
    if (!live) {
      intent = Intent(
        mx: 0,
        my: 0,
        aim: intent.aim,
        fire: false,
        roll: false,
        lob: false,
        refill: false,
        lobX: intent.lobX,
        lobY: intent.lobY,
      );
    }
    if (g.time - f.spawnedAt < RESPAWN_ROOT) {
      intent = Intent(
        mx: 0,
        my: 0,
        aim: intent.aim,
        fire: false,
        roll: false,
        lob: false,
        refill: false,
        lobX: intent.lobX,
        lobY: intent.lobY,
      );
    }
    _updateFighter(g, f, intent, dt);
  }

  updateShots(g, dt);
  updateLobs(g, dt);
  updateFx(g, dt);
  if (live) _checkWin(g);
}

Intent playerIntent(Fighter f, Input i) {
  final aim = i.aim ?? f.aim;
  final dist = math.min(f.range * 0.85, i.aimDist ?? f.range * 0.7);
  return Intent(
    mx: i.moveX,
    my: i.moveY,
    aim: aim,
    fire: i.firing,
    roll: i.roll,
    lob: i.lob,
    refill: i.refill,
    lobX: f.x + math.cos(aim) * dist,
    lobY: f.y + math.sin(aim) * dist,
  );
}

void _updateFighter(GameState g, Fighter f, Intent it, double dt) {
  final rolling = moveFighter(g, f, it, dt);
  _act(g, f, it, rolling);
}

bool moveFighter(GameState g, Fighter f, Intent it, double dt) {
  final t = g.time;
  var len = hypot(it.mx, it.my);
  final mx = len > 1 ? it.mx / len : it.mx;
  final my = len > 1 ? it.my / len : it.my;

  if (it.roll && t >= f.rollCdUntil && t >= f.rollUntil) {
    f.rollUntil = t + 0.26;
    f.rollCdUntil = t + 1.1;
    f.rollDir = len > 0.1 ? math.atan2(my, mx) : it.aim;
    f.refilling = false;
    _emit(g, f, GameEvent.roll);
  }
  final rolling = t < f.rollUntil;
  f.refilling = false;
  if (rolling) {
    f.vx = math.cos(f.rollDir) * f.speed * 2.6;
    f.vy = math.sin(f.rollDir) * f.speed * 2.6;
  } else {
    final sp = f.speed;
    final k = math.min(1, dt * 14);
    f.vx += (mx * sp - f.vx) * k;
    f.vy += (my * sp - f.vy) * k;
  }
  final px = f.x;
  final py = f.y;
  final res = moveFeet(g.terrain, f.x, f.y, f.vx * dt, f.vy * dt);
  f.x = res.x;
  f.y = res.y;
  if (res.hitX && !rolling) f.vx *= 0.3;
  if (res.hitY && !rolling) f.vy *= 0.3;
  final moved = hypot(f.x - px, f.y - py);
  f.walk += moved;
  if (f.ctrl == Control.bot) {
    f.ai.stuck = len > 0.3 && moved < f.speed * dt * 0.2 ? f.ai.stuck + dt : 0;
  }

  f.aim = it.aim;
  f.firing = it.fire && !rolling;
  final c = math.cos(it.aim);
  if (c > 0.2) {
    f.face = 1;
  } else if (c < -0.2) {
    f.face = -1;
  }
  return rolling;
}

void _act(GameState g, Fighter f, Intent it, bool rolling) {
  final t = g.time;
  if (it.fire && !rolling && t >= f.fireCdUntil) {
    f.fireCdUntil = t + f.fireRate;
    f.lastShotAt = t;
    f.shots++;
    final a = it.aim + (g.random.nextDouble() - 0.5) * 0.08;
    final shot = g.pools.takeShot()
      ..id = ++g.seq
      ..x = f.x + math.cos(a) * (RADIUS + 12)
      ..y = f.y + math.sin(a) * (RADIUS + 12)
      ..vx = math.cos(a) * SHOT_SPEED
      ..vy = math.sin(a) * SHOT_SPEED
      ..owner = f.id
      ..team = f.team
      ..color = f.color
      ..dist = 0
      ..max = f.range;
    g.shots.add(shot);
    _emit(g, f, GameEvent.shoot);
  }

  if (it.lob && !rolling && t >= f.lobCdUntil) {
    f.lobCdUntil = t + 2.4;
    f.lastShotAt = t;
    f.lastLobAt = t;
    final tx = clampV(it.lobX, RADIUS, W - RADIUS);
    final ty = clampV(it.lobY, RADIUS, H - RADIUS);
    final lob = g.pools.takeLob()
      ..id = ++g.seq
      ..x0 = f.x
      ..y0 = f.y
      ..x1 = tx
      ..y1 = ty
      ..t = 0
      ..dur = 0.62 + hypot(tx - f.x, ty - f.y) / 1800
      ..owner = f.id
      ..team = f.team
      ..color = f.color;
    g.lobs.add(lob);
    _emit(g, f, GameEvent.lob);
  }
}

void updateShots(GameState g, double dt) {
  var w = 0;
  final shots = g.shots;
  for (var i = 0; i < shots.length; i++) {
    final s = shots[i];
    s.x += s.vx * dt;
    s.y += s.vy * dt;
    s.dist += SHOT_SPEED * dt;
    var done = false;
    if (s.x < 0 ||
        s.y < 0 ||
        s.x > W ||
        s.y > H ||
        blocksPaint(g.terrain, s.x, s.y)) {
      _addSplat(g, s.x - s.vx * dt * 0.5, s.y - s.vy * dt * 0.5, 14, s.color);
      done = true;
    } else if (s.dist >= s.max) {
      _addSplat(g, s.x, s.y, 18, s.color);
      done = true;
    } else {
      for (final f in g.fighters) {
        if (!f.alive ||
            f.id == s.owner ||
            (s.team != null && f.team == s.team)) {
          continue;
        }
        if (hypot(f.x - s.x, f.y - s.y) > RADIUS + 7) continue;
        if (g.time < f.rollUntil || g.time < f.shieldUntil) continue;
        final owner = _fighterById(g, s.owner);
        owner.hits++;
        hurtFighter(g, f, owner, SHOT_DMG, s.vx, s.vy);
        _addSplat(g, s.x, s.y, 16, s.color);
        done = true;
        break;
      }
    }
    if (done) {
      g.pools.recycleShot(s);
    } else {
      shots[w++] = s;
    }
  }
  shots.length = w;
}

void updateLobs(GameState g, double dt) {
  var w = 0;
  final lobs = g.lobs;
  for (var i = 0; i < lobs.length; i++) {
    final l = lobs[i];
    l.t += dt / l.dur;
    if (l.t < 1) {
      lobs[w++] = l;
      continue;
    }
    _addSplat(g, l.x1, l.y1, LOB_RADIUS * 0.75, l.color);
    burst(g, l.x1, l.y1, l.color, g.lite ? 8 : 16, 380);
    _emit(g, null, GameEvent.splat);
    final owner = _fighterById(g, l.owner);
    for (final f in g.fighters) {
      if (!f.alive ||
          f.id == l.owner ||
          (l.team != null && f.team == l.team)) {
        continue;
      }
      if (hypot(f.x - l.x1, f.y - l.y1) > LOB_RADIUS + RADIUS * 0.5) {
        continue;
      }
      if (g.time < f.rollUntil || g.time < f.shieldUntil) continue;
      hurtFighter(g, f, owner, LOB_DMG, f.x - l.x1, f.y - l.y1);
    }
    g.pools.recycleLob(l);
  }
  lobs.length = w;
}

({double x, double y, double z}) lobPos(Lob l) {
  final t = math.min(1, l.t);
  return (
    x: l.x0 + (l.x1 - l.x0) * t,
    y: l.y0 + (l.y1 - l.y0) * t,
    z: math.sin(t * math.pi) *
        (90 + hypot(l.x1 - l.x0, l.y1 - l.y0) * 0.18),
  );
}

void hurtFighter(
  GameState g,
  Fighter f,
  Fighter by,
  double amount,
  double dx,
  double dy,
) {
  final dmg = g.mode == ModeId.onePop ? f.hp : amount;
  f.hp -= dmg;
  f.hitFlashUntil = g.time + 0.12;
  f.hitAt = g.time;
  by.splats++;
  final d = hypot(dx, dy);
  final inv = d == 0 ? 1.0 : 1 / d;
  f.vx += dx * inv * 140;
  f.vy += dy * inv * 140;
  burst(g, f.x, f.y, by.color, g.lite ? 4 : 8, 260);
  if (f.isPlayer) g.shake = math.max(g.shake, 6);
  _emit(g, f, GameEvent.hurt);
  if (f.hp > 0) return;

  f.alive = false;
  f.hp = 0;
  f.koAt = g.time;
  f.rollUntil = 0;
  f.kos++;
  by.tags++;
  if (by.team != null) {
    if (by.team == Team.sun) {
      g.teamScore = TeamScore(sun: g.teamScore.sun + 1, surf: g.teamScore.surf);
    } else {
      g.teamScore = TeamScore(sun: g.teamScore.sun, surf: g.teamScore.surf + 1);
    }
  }
  if (g.mode == ModeId.lastSplash) {
    f.eliminated = true;
  } else {
    f.respawnAt = g.time + 2.2;
  }
  _addSplat(g, f.x, f.y, 62, by.color);
  burst(g, f.x, f.y, by.color, g.lite ? 10 : 22, 460);
  final fl = g.pools.takeFloater()
    ..x = by.x
    ..y = by.y - 60
    ..text = g.mode == ModeId.lastSplash ? 'OUT!' : '+1 TAG'
    ..color = by.color
    ..life = 1.1;
  g.floaters.add(fl);
  g.outbox?.floaters.add(
    Floater()
      ..x = fl.x
      ..y = fl.y
      ..text = fl.text
      ..color = fl.color
      ..life = fl.life,
  );
  g.events.add(by.isPlayer ? GameEvent.tag : GameEvent.ko);
  g.outbox?.events.add(
    NetEvent(id: by.id, e: GameEvent.tag, victim: f.id),
  );
  if (by.isPlayer || f.isPlayer) g.shake = 12;

  if (by.alive && by.hp < by.maxHp) {
    final gained = math.min(
      by.maxHp - by.hp,
      (by.maxHp * KO_HEAL).round().toDouble(),
    );
    by.hp += gained;
    final heal = g.pools.takeFloater()
      ..x = by.x
      ..y = by.y - 22
      ..text = '+${gained.round()} HP'
      ..color = '#42E0B1'
      ..life = 1.1;
    g.floaters.add(heal);
    g.outbox?.floaters.add(
      Floater()
        ..x = heal.x
        ..y = heal.y
        ..text = heal.text
        ..color = heal.color
        ..life = heal.life,
    );
    burst(g, by.x, by.y, '#42E0B1', g.lite ? 4 : 8, 200);
  }
}

void _respawn(GameState g, Fighter f) {
  final spawns = g.terrain.spawns;
  var best = f.spawn;
  var bestD = -1.0;
  for (var i = 0; i < spawns.length; i++) {
    final sp = spawns[i];
    final dists = g.fighters
        .where((o) => o.alive && enemies(f, o))
        .map((o) => hypot(o.x - sp.x, o.y - sp.y));
    final d = dists.isEmpty
        ? 99999.0
        : dists.reduce((a, b) => a < b ? a : b);
    if (d > bestD) {
      bestD = d;
      best = i;
    }
  }
  final sp = spawns[best];
  f
    ..x = sp.x
    ..y = sp.y
    ..vx = 0
    ..vy = 0
    ..hp = f.maxHp
    ..paint = 100
    ..alive = true
    ..shieldUntil = g.time + 1.5
    ..rollUntil = 0
    ..spawnedAt = g.time;
  f.ai.path.clear();
  f.ai.nextThink = 0;
}

void _checkWin(GameState g) {
  final fs = g.fighters;
  WinnerInfo? win;
  if (g.mode == ModeId.duoDash) {
    if (g.teamScore.sun >= g.target) {
      win = _teamWin(g, Team.sun);
    } else if (g.teamScore.surf >= g.target) {
      win = _teamWin(g, Team.surf);
    }
  } else if (g.mode == ModeId.lastSplash) {
    final standing = fs.where((f) => !f.eliminated).toList();
    if (standing.length <= 1) {
      win = _soloWin(standing.isEmpty ? _leader(g) : standing.first);
    }
  } else {
    Fighter? top;
    for (final f in fs) {
      if (f.tags >= g.target) {
        top = f;
        break;
      }
    }
    if (top != null) win = _soloWin(top);
  }
  if (win == null && g.time >= g.duration) {
    if (g.mode == ModeId.duoDash) {
      win = _teamWin(
        g,
        g.teamScore.sun >= g.teamScore.surf ? Team.sun : Team.surf,
      );
    } else {
      win = _soloWin(_leader(g));
    }
  }
  if (win != null) {
    g.winner = win;
    g.phase = Phase.over;
    g.overAt = g.time;
    _emit(g, null, GameEvent.win);
    for (final f in fs) {
      f.vx = 0;
      f.vy = 0;
    }
  }
}

WinnerInfo _soloWin(Fighter f) => WinnerInfo(
      ids: [f.id],
      label:
          '${f.ctrl == Control.bot ? f.name : f.name.toUpperCase()} WINS!',
    );

WinnerInfo _teamWin(GameState g, Team t) => WinnerInfo(
      ids: g.fighters.where((f) => f.team == t).map((f) => f.id).toList(),
      label: t == Team.sun ? 'TEAM SUN WINS!' : 'TEAM SURF WINS!',
    );

Fighter _leader(GameState g) {
  int aliveRank(Fighter f) => f.alive && !f.eliminated ? 1 : 0;

  final sorted = [...g.fighters]..sort((a, b) {
      final c = aliveRank(b) - aliveRank(a);
      if (c != 0) return c;
      final t = b.tags.compareTo(a.tags);
      if (t != 0) return t;
      final h = b.hp.compareTo(a.hp);
      if (h != 0) return h;
      return b.splats.compareTo(a.splats);
    });
  return sorted.first;
}

MatchResult buildResult(GameState g) {
  final w = g.winner ?? _soloWin(_leader(g));
  final player = g.fighters.firstWhere((f) => f.isPlayer);
  int winnerRank(CharId id) => w.ids.contains(id) ? 1 : 0;

  final order = [...g.fighters]..sort((a, b) {
      if (g.mode == ModeId.duoDash && a.team != b.team) {
        return w.ids.contains(a.id) ? -1 : 1;
      }
      if (g.mode == ModeId.lastSplash) {
        final c = winnerRank(b.id) - winnerRank(a.id);
        if (c != 0) return c;
        final t = b.tags.compareTo(a.tags);
        if (t != 0) return t;
        return a.kos.compareTo(b.kos);
      }
      final c = winnerRank(b.id) - winnerRank(a.id);
      if (c != 0) return c;
      final t = b.tags.compareTo(a.tags);
      if (t != 0) return t;
      return b.splats.compareTo(a.splats);
    });
  return MatchResult(
    mode: g.mode,
    mapId: g.map.id,
    duration: math.max(0, g.time).roundToDouble(),
    winnerIds: w.ids,
    winnerLabel: w.label,
    playerWon: w.ids.contains(player.id),
    teams: g.mode == ModeId.duoDash
        ? TeamScore(sun: g.teamScore.sun, surf: g.teamScore.surf)
        : null,
    rows: [
      for (var i = 0; i < order.length; i++)
        MatchResultRow(
          id: order[i].id,
          isPlayer: order[i].isPlayer,
          tags: order[i].tags,
          splats: order[i].splats,
          shots: order[i].shots,
          hits: order[i].hits,
          kos: order[i].kos,
          team: order[i].team,
          place: i + 1,
        ),
    ],
  );
}

void _addSplat(GameState g, double x, double y, double r, String color) {
  final s = g.pools.takePaintSplat()
    ..x = x
    ..y = y
    ..r = r
    ..color = color
    ..seed = g.random.nextDouble() * 1000;
  g.pendingSplats.add(s);
  final box = g.outbox;
  if (box != null) {
    box.splats.add(
      g.pools.takePaintSplat()
        ..x = s.x
        ..y = s.y
        ..r = s.r
        ..color = s.color
        ..seed = s.seed,
    );
  }
}

void burst(
  GameState g,
  double x,
  double y,
  String color,
  int n,
  double speed,
) {
  g.outbox?.bursts.add(
    Burst(x: x, y: y, color: color, n: n, speed: speed),
  );
  for (var i = 0; i < n; i++) {
    final a = g.random.nextDouble() * math.pi * 2;
    final s = speed * (0.35 + g.random.nextDouble() * 0.65);
    final p = g.pools.takeParticle()
      ..x = x
      ..y = y
      ..vx = math.cos(a) * s
      ..vy = math.sin(a) * s
      ..life = 0.45 + g.random.nextDouble() * 0.3
      ..max = 0.75
      ..color = color
      ..size = 4 + g.random.nextDouble() * 6;
    g.particles.add(p);
  }
}

void updateFx(GameState g, double dt) {
  final particles = g.particles;
  var pw = 0;
  for (var i = 0; i < particles.length; i++) {
    final p = particles[i];
    p.x += p.vx * dt;
    p.y += p.vy * dt;
    p.vx *= 1 - dt * 4;
    p.vy *= 1 - dt * 4;
    p.life -= dt;
    if (p.life > 0) {
      particles[pw++] = p;
    } else {
      g.pools.recycleParticle(p);
    }
  }
  particles.length = pw;
  while (particles.length > g.maxParticles) {
    g.pools.recycleParticle(particles.removeLast());
  }

  final floaters = g.floaters;
  var fw = 0;
  for (var i = 0; i < floaters.length; i++) {
    final fl = floaters[i];
    fl.y -= 40 * dt;
    fl.life -= dt;
    if (fl.life > 0) {
      floaters[fw++] = fl;
    } else {
      g.pools.recycleFloater(fl);
    }
  }
  floaters.length = fw;
  while (floaters.length > g.maxFloaters) {
    g.pools.recycleFloater(floaters.removeLast());
  }
}