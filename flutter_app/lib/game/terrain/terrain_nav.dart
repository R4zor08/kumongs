/// Coarse nav grid, A*, nearest walkable cell, connected-region pruning.
/// Source: `src/shared/splatik/terrain.ts`
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'terrain_physics.dart';
import 'terrain_types.dart';

const List<List<double>> navDirs = [
  [1, 0, 1],
  [-1, 0, 1],
  [0, 1, 1],
  [0, -1, 1],
  [1, 1, 1.414],
  [1, -1, 1.414],
  [-1, 1, 1.414],
  [-1, -1, 1.414],
];

int _navCell(double x, double y) {
  final cx = math.max(0, math.min(nw - 1, (x / nav).floor()));
  final cy = math.max(0, math.min(nh - 1, ((y + feetOff) / nav).floor()));
  return cy * nw + cx;
}

TerrainPoint _navPoint(int i) =>
    TerrainPoint((i % nw) * nav + nav / 2, (i ~/ nw) * nav + nav / 2 - feetOff);

void fillNavGrid(Terrain t) {
  for (var cy = 0; cy < nh; cy++) {
    for (var cx = 0; cx < nw; cx++) {
      t.nav[cy * nw +
          cx] = feetFit(t, cx * nav + nav / 2, cy * nav + nav / 2 - feetOff, 3)
          ? 1
          : 0;
    }
  }
  keepLargestRegion(t);
}

TerrainPoint nearestFree(Terrain t, double x, double y) {
  final start = _navCell(x, y);
  if (t.nav[start] != 0) return _navPoint(start);
  final sx = start % nw;
  final sy = start ~/ nw;
  for (var r = 1; r < math.max(nw, nh); r++) {
    var best = -1;
    var bestD = double.infinity;
    for (var dy = -r; dy <= r; dy++) {
      for (var dx = -r; dx <= r; dx++) {
        if (math.max(dx.abs(), dy.abs()) != r) continue;
        final cx = sx + dx;
        final cy = sy + dy;
        if (cx < 0 ||
            cy < 0 ||
            cx >= nw ||
            cy >= nh ||
            t.nav[cy * nw + cx] == 0) {
          continue;
        }
        final d = dx * dx + dy * dy;
        if (d < bestD) {
          bestD = d.toDouble();
          best = cy * nw + cx;
        }
      }
    }
    if (best >= 0) return _navPoint(best);
  }
  return TerrainPoint(x, y);
}

/// Reused A* scratch buffers — avoids ~16KB heap churn per [findPath].
class _PathWorkspace {
  _PathWorkspace()
    : gScore = Float32List(nw * nh),
      fScore = Float32List(nw * nh),
      from = Int32List(nw * nh),
      closed = Int32List(nw * nh),
      open = <int>[],
      visit = Int32List(nw * nh);

  final Float32List gScore;
  final Float32List fScore;
  final Int32List from;
  final Int32List closed;
  final Int32List visit;
  final List<int> open;
  int stamp = 1;

  void begin() {
    stamp++;
    if (stamp == 0x7fffffff) {
      visit.fillRange(0, visit.length, 0);
      closed.fillRange(0, closed.length, 0);
      stamp = 1;
    }
    open.clear();
  }

  bool seen(int i) => visit[i] == stamp;

  void touch(int i) => visit[i] = stamp;
}

final _PathWorkspace _pathWs = _PathWorkspace();

List<TerrainPoint>? findPath(
  Terrain t,
  double fx,
  double fy,
  double tx,
  double ty,
) {
  var s = _navCell(fx, fy);
  if (t.nav[s] == 0) {
    final p = nearestFree(t, fx, fy);
    s = _navCell(p.x, p.y);
  }
  var goal = _navCell(tx, ty);
  if (t.nav[goal] == 0) {
    final p = nearestFree(t, tx, ty);
    goal = _navCell(p.x, p.y);
  }
  if (s == goal) return [_navPoint(goal)];

  final ws = _pathWs..begin();
  final g = ws.gScore;
  final from = ws.from;
  final closed = ws.closed;
  final f = ws.fScore;
  final open = ws.open;
  final stamp = ws.stamp;
  final gx = goal % nw;
  final gy = goal ~/ nw;
  double h(int i) => math.sqrt(
    ((i % nw) - gx) * ((i % nw) - gx) + ((i ~/ nw) - gy) * ((i ~/ nw) - gy),
  );

  ws.touch(s);
  g[s] = 0;
  f[s] = h(s);
  from[s] = -1;
  open.add(s);

  while (open.isNotEmpty) {
    var bi = 0;
    for (var i = 1; i < open.length; i++) {
      if (f[open[i]] < f[open[bi]]) bi = i;
    }
    final cur = open[bi];
    open[bi] = open.last;
    open.removeLast();
    if (cur == goal) break;
    if (closed[cur] == stamp) continue;
    closed[cur] = stamp;
    final cx = cur % nw;
    final cy = cur ~/ nw;
    for (final d in navDirs) {
      final dx = d[0].toInt();
      final dy = d[1].toInt();
      final c = d[2];
      final nx = cx + dx;
      final ny = cy + dy;
      if (nx < 0 || ny < 0 || nx >= nw || ny >= nh) continue;
      final ni = ny * nw + nx;
      if (t.nav[ni] == 0 || closed[ni] == stamp) continue;
      if (dx != 0 &&
          dy != 0 &&
          (t.nav[cy * nw + nx] == 0 || t.nav[ny * nw + cx] == 0)) {
        continue;
      }
      final ng = g[cur] + c;
      final first = !ws.seen(ni);
      if (first || ng < g[ni]) {
        ws.touch(ni);
        g[ni] = ng;
        f[ni] = ng + h(ni);
        from[ni] = cur;
        open.add(ni);
      }
    }
  }

  if (goal != s && (!ws.seen(goal) || from[goal] < 0)) return null;
  final path = <TerrainPoint>[];
  for (var i = goal; i != s && i >= 0; i = from[i]) {
    path.add(_navPoint(i));
  }
  return path.reversed.toList();
}

List<int> regions(Terrain t, [Int32List? labelOut]) {
  final label = labelOut ?? Int32List(nw * nh);
  final sizes = <int>[];
  for (var i = 0; i < nw * nh; i++) {
    if (t.nav[i] == 0 || label[i] != 0) continue;
    sizes.add(0);
    final id = sizes.length;
    final stack = <int>[i];
    label[i] = id;
    while (stack.isNotEmpty) {
      final c = stack.removeLast();
      sizes[id - 1]++;
      final cx = c % nw;
      final cy = c ~/ nw;
      for (final d in navDirs) {
        final dx = d[0].toInt();
        final dy = d[1].toInt();
        if (dx != 0 && dy != 0) continue;
        final nx = cx + dx;
        final ny = cy + dy;
        if (nx < 0 || ny < 0 || nx >= nw || ny >= nh) continue;
        final ni = ny * nw + nx;
        if (t.nav[ni] != 0 && label[ni] == 0) {
          label[ni] = id;
          stack.add(ni);
        }
      }
    }
  }
  return sizes;
}

void keepLargestRegion(Terrain t) {
  final label = Int32List(nw * nh);
  final sizes = regions(t, label);
  var best = 0;
  for (var i = 1; i < sizes.length; i++) {
    if (sizes[i] > sizes[best]) best = i;
  }
  final keep = best + 1;
  for (var i = 0; i < nw * nh; i++) {
    if (t.nav[i] != 0 && label[i] != keep) t.nav[i] = 0;
  }
}
