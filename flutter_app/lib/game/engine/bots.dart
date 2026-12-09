/// Bot intent and target scoring.
library;

import 'dart:math' as math;

import '../../data/ids.dart';
import '../terrain/terrain.dart';
import 'geo.dart';
import 'types.dart';

Intent botIntent(GameState g, Fighter f) {
  final sk = skillByDifficulty[g.difficulty]!;
  final ai = f.ai;
  final t = g.time;
  if (t >= ai.nextThink) {
    final thinkJitter =
        g.difficulty == Difficulty.insane
            ? (0.55 + g.random.nextDouble() * 0.35)
            : (0.7 + g.random.nextDouble() * 0.6);
    ai.nextThink = t + sk.think * thinkJitter;
    final foes = g.fighters.where((o) => o.alive && enemies(f, o)).toList();
    foes.sort((a, b) => botScore(f, a, g).compareTo(botScore(f, b, g)));
    final tgt = foes.isEmpty ? null : foes.first;
    ai.target = tgt?.id;
    ai.aimErr = (g.random.nextDouble() - 0.5) * 2 * sk.aimErr;
    if (g.random.nextDouble() < 0.25 || ai.stuck > 0.4) ai.strafe = -ai.strafe;
    final stuck = ai.stuck > 0.4;
    ai.refill = false;
    if (tgt != null) {
      final d = hypot(tgt.x - f.x, tgt.y - f.y);
      final pref = f.range * 0.62;
      final ang = math.atan2(tgt.y - f.y, tgt.x - f.x);
      final toward = ai.refill
          ? -1.0
          : (d > pref + 60 ? 1.0 : (d < pref - 90 ? -0.8 : 0.0));
      final side = ang + math.pi / 2;
      ai.tx =
          f.x + math.cos(ang) * toward * 160 + math.cos(side) * ai.strafe * 120;
      ai.ty =
          f.y + math.sin(ang) * toward * 160 + math.sin(side) * ai.strafe * 120;
      ai.firing =
          !ai.refill &&
          d < f.range * 0.95 &&
          clearLine(g.map, f.x, f.y, tgt.x, tgt.y, g.terrain) &&
          g.random.nextDouble() < sk.fire;
      if (!clearLine(g.map, f.x, f.y, tgt.x, tgt.y, g.terrain) && !ai.refill) {
        ai.tx = tgt.x;
        ai.ty = tgt.y;
      }
    } else {
      ai.tx = W / 2 + (g.random.nextDouble() - 0.5) * 800;
      ai.ty = H / 2 + (g.random.nextDouble() - 0.5) * 600;
      ai.firing = false;
    }
    if (stuck) {
      ai.tx = f.x + (g.random.nextDouble() - 0.5) * 500;
      ai.ty = f.y + (g.random.nextDouble() - 0.5) * 500;
      ai.stuck = 0;
    }
    final goal = nearestFree(g.terrain, ai.tx, ai.ty);
    ai.tx = goal.x;
    ai.ty = goal.y;
    _refreshBotPath(g, f, ai, wasStuck: stuck);
  }

  Fighter? target;
  if (ai.target != null) {
    for (final o in g.fighters) {
      if (o.id == ai.target && o.alive) {
        target = o;
        break;
      }
    }
  }

  var aim = f.aim;
  var lob = false;
  if (target != null) {
    final d = hypot(target.x - f.x, target.y - f.y);
    final lead =
        (d / SHOT_SPEED) *
        (g.difficulty == Difficulty.easy
            ? 0.2
            : g.difficulty == Difficulty.insane
            ? 1.0
            : 0.8);
    aim =
        math.atan2(
          target.y + target.vy * lead - f.y,
          target.x + target.vx * lead - f.x,
        ) +
        ai.aimErr +
        (g.random.nextDouble() - 0.5) * 0.04;
    if (t >= f.lobCdUntil &&
        d < f.range * 0.85 &&
        !clearLine(g.map, f.x, f.y, target.x, target.y, g.terrain) &&
        g.random.nextDouble() < sk.lob * 0.03) {
      lob = true;
    }
  }

  final path = ai.path;
  while (path.length > 1 && hypot(path[0].x - f.x, path[0].y - f.y) < 22) {
    path.removeAt(0);
  }
  var sx = ai.tx;
  var sy = ai.ty;
  if (path.isNotEmpty && !walkLine(g.terrain, f.x, f.y, ai.tx, ai.ty)) {
    sx = path[0].x;
    sy = path[0].y;
    for (var i = math.min(path.length - 1, 7); i > 0; i -= 2) {
      if (walkLine(g.terrain, f.x, f.y, path[i].x, path[i].y)) {
        sx = path[i].x;
        sy = path[i].y;
        break;
      }
    }
  }
  var mx = sx - f.x;
  var my = sy - f.y;
  final ml = hypot(mx, my);
  if (ml < 20) {
    mx = 0;
    my = 0;
  } else {
    mx /= ml;
    my /= ml;
  }

  var roll = false;
  if (sk.dodge > 0 && t >= f.rollCdUntil) {
    for (final s in g.shots) {
      if (s.owner == f.id || (s.team != null && s.team == f.team)) continue;
      final dx = f.x - s.x;
      final dy = f.y - s.y;
      final dist = hypot(dx, dy);
      if (dist < 150 &&
          (dx * s.vx + dy * s.vy) / (dist * SHOT_SPEED) > 0.9 &&
          g.random.nextDouble() <
              sk.dodge *
                  (g.difficulty == Difficulty.insane ? 0.18 : 0.12)) {
        for (final dir in [ai.strafe, -ai.strafe]) {
          final side = math.atan2(s.vy, s.vx) + (math.pi / 2) * dir;
          if (feetFit(
            g.terrain,
            f.x + math.cos(side) * 90,
            f.y + math.sin(side) * 90,
          )) {
            roll = true;
            mx = math.cos(side);
            my = math.sin(side);
            break;
          }
        }
        break;
      }
    }
  }

  return Intent(
    mx: mx,
    my: my,
    aim: aim,
    fire: ai.firing,
    roll: roll,
    lob: lob,
    refill: false,
    lobX: target?.x ?? 0,
    lobY: target?.y ?? 0,
  );
}

void _refreshBotPath(
  GameState g,
  Fighter f,
  FighterAi ai, {
  required bool wasStuck,
}) {
  final goalX = ai.tx;
  final goalY = ai.ty;
  final pathEnd = ai.path.isNotEmpty ? ai.path.last : null;
  final pathStillGood =
      !ai.needRepath &&
      !wasStuck &&
      pathEnd != null &&
      hypot(pathEnd.x - goalX, pathEnd.y - goalY) < 80;

  if (pathStillGood) {
    return;
  }

  if (g.pathBudget <= 0) {
    ai.needRepath = true;
    ai.nextThink = math.min(ai.nextThink, g.time + 0.05);
    return;
  }

  g.pathBudget--;
  ai.needRepath = false;
  final pathWaypoints = findPath(g.terrain, f.x, f.y, goalX, goalY);
  ai.path
    ..clear()
    ..addAll((pathWaypoints ?? []).map((p) => PathPoint(p.x, p.y)));
}

double botScore(Fighter f, Fighter o, GameState g) {
  final d = hypot(o.x - f.x, o.y - f.y);
  final seen = clearLine(g.map, f.x, f.y, o.x, o.y, g.terrain) ? 0 : 260;
  final weak = (o.hp / o.maxHp) * 120;
  return d + seen + weak;
}
