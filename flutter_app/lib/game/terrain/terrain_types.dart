/// Terrain layout types and arena collision/nav constants.
/// Source: `src/shared/splatik/terrain.ts`
library;

import 'dart:typed_data';

import '../../core/constants.dart';

/// Restricted terrain. Low kinds stop feet but let paint fly over;
/// tall kinds stop feet and paint.
enum HazardKind {
  water,
  lava,
  chasm,
  terrace,
  foliage,
  wall,
  building,
}

enum BridgeKind { planks, stone, steps }

enum DecalKind { dance, path, mosaic }

const Map<HazardKind, bool> tall = {
  HazardKind.water: false,
  HazardKind.lava: false,
  HazardKind.chasm: false,
  HazardKind.terrace: false,
  HazardKind.foliage: true,
  HazardKind.wall: true,
  HazardKind.building: true,
};

class Hazard {
  const Hazard({required this.kind, required this.pts});

  final HazardKind kind;
  final List<double> pts;
}

/// Walkable rect over low terrain: bridge, dock, pier, stepping path.
class Bridge {
  const Bridge({
    required this.kind,
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    this.vertical,
  });

  final BridgeKind kind;
  final double x;
  final double y;
  final double w;
  final double h;
  final bool? vertical;
}

/// Visual floor zones; always walkable for gameplay.
class Decal {
  const Decal({
    required this.kind,
    required this.x,
    required this.y,
    required this.w,
    required this.h,
  });

  final DecalKind kind;
  final double x;
  final double y;
  final double w;
  final double h;
}

class TerrainPoint {
  const TerrainPoint(this.x, this.y);

  final double x;
  final double y;
}

class TerrainLayout {
  const TerrainLayout({
    required this.hazards,
    required this.bridges,
    required this.decals,
    required this.spawns,
    required this.rule,
  });

  final List<Hazard> hazards;
  final List<Bridge> bridges;
  final List<Decal> decals;
  final List<TerrainPoint> spawns;
  final String rule;
}

/// Mask cells are 10px. 0 = walkable, 1 = low terrain, 2 = solid.
const int cell = 10;

/// Feet circle radius; offset below body centre.
const int foot = 20;
const int feetOff = 14;

/// Navigation cells for bots are 20px.
const int nav = 20;

int get mw => (arenaWidth / cell).floor();
int get mh => (arenaHeight / cell).floor();
int get nw => (arenaWidth / nav).floor();
int get nh => (arenaHeight / nav).floor();

class Terrain {
  Terrain({
    required this.layout,
    required this.mask,
    required this.nav,
    required this.spawns,
  });

  final TerrainLayout layout;
  final Uint8List mask;
  final Uint8List nav;
  List<TerrainPoint> spawns;
}