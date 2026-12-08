/// SPLATIK arena terrain: hazards, collision mask, feet movement and bot nav.
/// Source: `src/shared/splatik/terrain.ts`
library;

import 'dart:typed_data';

import '../../data/ids.dart';
import '../../data/models.dart';
import 'terrain_layouts.dart';
import 'terrain_nav.dart';
import 'terrain_physics.dart';
import 'terrain_types.dart';

export 'terrain_layouts.dart';
export 'terrain_nav.dart';
export 'terrain_physics.dart';
export 'terrain_types.dart';

final Map<MapId, Terrain> _cache = {};

Terrain buildTerrain(ArenaMap map) {
  final hit = _cache[map.id];
  if (hit != null) return hit;

  final layout = terrainLayouts[map.id]!;
  final obstacles = map.obstacles
      .map((o) => (x: o.x, y: o.y, w: o.w, h: o.h))
      .toList();
  final mask = buildMask(layout, obstacles);
  final t = Terrain(
    layout: layout,
    mask: mask,
    nav: Uint8List(nw * nh),
    spawns: [],
  );
  fillNavGrid(t);
  t.spawns = layout.spawns
      .map((s) => nearestFree(t, s.x, s.y))
      .toList();
  _cache[map.id] = t;
  return t;
}

/// Clears the per-map terrain cache (e.g. after hot reload in dev).
void clearTerrainCache() => _cache.clear();