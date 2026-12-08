/// Collision mask sampling, feet fit, movement and paint line tests.
/// Source: `src/shared/splatik/terrain.ts`
library;

import 'dart:math' as math;
import 'dart:typed_data';

import '../../core/constants.dart';
import 'terrain_types.dart';

final List<List<double>> _ring = List.generate(12, (i) {
  final a = (i / 12) * math.pi * 2;
  return [math.cos(a), math.sin(a)];
});

bool inPoly(double x, double y, List<double> p) {
  var inside = false;
  for (var i = 0, j = p.length - 2; i < p.length; j = i, i += 2) {
    final xi = p[i];
    final yi = p[i + 1];
    final xj = p[j];
    final yj = p[j + 1];
    if ((yi > y) != (yj > y) && x < ((xj - xi) * (y - yi)) / (yj - yi) + xi) {
      inside = !inside;
    }
  }
  return inside;
}

int cellAt(Terrain t, double x, double y) {
  if (x < 0 || y < 0 || x >= arenaWidth || y >= arenaHeight) return 2;
  return t.mask[(y / cell).floor() * mw + (x / cell).floor()];
}

bool feetFit(Terrain t, double x, double y, [int pad = 0]) {
  final fy = y + feetOff;
  final r = foot + pad;
  if (cellAt(t, x, fy) != 0) return false;
  for (final cs in _ring) {
    if (cellAt(t, x + cs[0] * r, fy + cs[1] * r) != 0) return false;
  }
  for (final cs in _ring) {
    if (cellAt(t, x + cs[0] * r * 0.55, fy + cs[1] * r * 0.55) != 0) {
      return false;
    }
  }
  return true;
}

class MoveFeetResult {
  const MoveFeetResult({
    required this.x,
    required this.y,
    required this.hitX,
    required this.hitY,
  });

  final double x;
  final double y;
  final bool hitX;
  final bool hitY;
}

MoveFeetResult moveFeet(Terrain t, double x, double y, double dx, double dy) {
  final steps = math.max(1, (math.sqrt(dx * dx + dy * dy) / 6).ceil());
  final sx = dx / steps;
  final sy = dy / steps;
  var hitX = false;
  var hitY = false;
  for (var i = 0; i < steps; i++) {
    if (feetFit(t, x + sx, y + sy)) {
      x += sx;
      y += sy;
      continue;
    }
    if (sx != 0 && feetFit(t, x + sx, y)) {
      x += sx;
      hitY = true;
      continue;
    }
    if (sy != 0 && feetFit(t, x, y + sy)) {
      y += sy;
      hitX = true;
      continue;
    }
    hitX = hitX || sx != 0;
    hitY = hitY || sy != 0;
    break;
  }
  return MoveFeetResult(x: x, y: y, hitX: hitX, hitY: hitY);
}

bool blocksPaint(Terrain t, double x, double y) => cellAt(t, x, y) == 2;

bool paintLine(Terrain t, double x0, double y0, double x1, double y1) {
  final d = math.sqrt((x1 - x0) * (x1 - x0) + (y1 - y0) * (y1 - y0));
  final n = math.max(1, (d / 8).ceil());
  for (var i = 1; i < n; i++) {
    if (blocksPaint(t, x0 + ((x1 - x0) * i) / n, y0 + ((y1 - y0) * i) / n)) {
      return false;
    }
  }
  return true;
}

bool walkLine(Terrain t, double x0, double y0, double x1, double y1) {
  final d = math.sqrt((x1 - x0) * (x1 - x0) + (y1 - y0) * (y1 - y0));
  final n = math.max(1, (d / 10).ceil());
  for (var i = 1; i <= n; i++) {
    if (!feetFit(
      t,
      x0 + ((x1 - x0) * i) / n,
      y0 + ((y1 - y0) * i) / n,
      1,
    )) {
      return false;
    }
  }
  return true;
}

Uint8List buildMask(TerrainLayout layout, List<({double x, double y, double w, double h})> obstacles) {
  final mask = Uint8List(mw * mh);
  for (var cy = 0; cy < mh; cy++) {
    for (var cx = 0; cx < mw; cx++) {
      final x = cx * cell + cell / 2;
      final y = cy * cell + cell / 2;
      var v = 0;
      for (final h in layout.hazards) {
        if (!inPoly(x, y, h.pts)) continue;
        if (tall[h.kind]!) {
          v = 2;
          break;
        }
        v = 1;
      }
      if (v == 1 &&
          layout.bridges.any(
            (b) => x >= b.x && x <= b.x + b.w && y >= b.y && y <= b.y + b.h,
          )) {
        v = 0;
      }
      if (v != 2 &&
          obstacles.any(
            (o) => x >= o.x && x <= o.x + o.w && y >= o.y && y <= o.y + o.h,
          )) {
        v = 2;
      }
      mask[cy * mw + cx] = v;
    }
  }
  return mask;
}