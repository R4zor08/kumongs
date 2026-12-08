/// Maps live [`Fighter`] / [`GameState`] into sprite animation input.
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../../core/theme.dart';
import '../../data/ids.dart';
import '../engine/types.dart';
import 'sprite_atlas.dart';

/// Roll dodge length in seconds (matches web `render.ts` / engine).
const double kRollTime = 0.26;

/// Ground offset below fighter origin (web `FEET`).
const double kFeetOffset = 22;

/// Knocked-out body visibility window (web `KO_SHOWN`).
const double kKoShown = 1.9;

/// Direction + gameplay flags for one fighter this frame.
AnimInput animInputFor(Fighter f, GameState g) {
  final t = g.time;
  final speed = math.sqrt(f.vx * f.vx + f.vy * f.vy);
  final shooting =
      f.firing || t - f.lastShotAt < 0.7 || t - f.lastLobAt < 0.5;
  final dir = !shooting && speed > f.speed * 0.15
      ? math.atan2(f.vy, f.vx)
      : f.aim;

  MatchOutcome? outcome;
  if (g.phase == Phase.over) {
    outcome =
        g.winner != null && g.winner!.ids.contains(f.id)
            ? MatchOutcome.victory
            : MatchOutcome.defeat;
  }

  return AnimInput(
    t: t,
    alive: f.alive,
    koAt: f.koAt,
    spawnedAt: f.spawnedAt,
    moving: speed / math.max(1, f.speed),
    rollStart: f.rollUntil > 0 ? f.rollUntil - kRollTime : -99,
    rollUntil: f.rollUntil > 0 ? f.rollUntil : -99,
    hitAt: f.hitAt,
    lastShotAt: f.lastShotAt,
    lastLobAt: f.lastLobAt,
    firing: f.firing,
    refilling: f.refilling,
    outcome: outcome,
    dir: dir,
  );
}

/// Alpha for a fighter sprite (fade while KO body is shown).
double fighterSpriteAlpha(Fighter f, double t) {
  if (f.alive) return 1;
  return math.max(
    0,
    math.min(1, (kKoShown - (t - f.koAt)) / 0.35),
  );
}

/// Per-match animation tracks keyed by fighter id.
class FighterAnimTracks {
  final Map<CharId, AnimTrack> _tracks = {};

  AnimTrack trackFor(Fighter f, double t) {
    return _tracks.putIfAbsent(
      f.id,
      () => newTrack(t, flip: f.face < 0 ? -1 : 1),
    );
  }

  void clear() => _tracks.clear();
}

/// Portrait / solid stand-in while the HD atlas is still loading (never a plain circle body).
void drawFallbackFighter(
  Canvas canvas,
  Fighter f,
  ui.Image? portrait,
  double alpha, {
  required bool flash,
}) {
  canvas.save();
  canvas.translate(0, 0);
  final face = f.face < 0 ? -1.0 : 1.0;
  canvas.scale(face, 1);
  final paint = Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: alpha);

  final img = portrait;
  final body = _fighterColor(f.color);
  if (img != null && img.width > 0) {
    final path = Path()
      ..addOval(Rect.fromCenter(center: const Offset(0, -46), width: 80, height: 104));
    canvas.save();
    canvas.clipPath(path);
    final iw = img.width.toDouble();
    final ih = img.height.toDouble();
    final side = math.min(iw, ih * 0.85);
    final sx = (iw - side) / 2;
    final sy = ih * 0.05;
    canvas.drawImageRect(
      img,
      Rect.fromLTWH(sx, sy, side, side),
      const Rect.fromLTWH(-48, -100, 96, 96),
      paint,
    );
    canvas.restore();
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, -46), width: 80, height: 104),
      Paint()
        ..color = SplatikColors.ink.withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, -46), width: 80, height: 104),
      Paint()
        ..color = body.withValues(alpha: alpha * 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  } else {
    // Soft capsule stand-in (not a circle) until portrait arrives.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-28, -90, 56, 90),
        const Radius.circular(28),
      ),
      Paint()..color = body.withValues(alpha: alpha),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-28, -90, 56, 90),
        const Radius.circular(28),
      ),
      Paint()
        ..color = SplatikColors.ink.withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5,
    );
  }

  if (flash) {
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, -46), width: 80, height: 104),
      Paint()..color = const Color(0x8CFFFFFF),
    );
  }
  canvas.restore();
}

Color _fighterColor(String hex) {
  var h = hex.trim();
  if (h.startsWith('#')) h = h.substring(1);
  if (h.length == 6) h = 'FF$h';
  return Color(int.tryParse(h, radix: 16) ?? 0xFFFF7900);
}