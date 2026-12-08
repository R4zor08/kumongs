/// Shared geometry and team helpers.
library;

import 'dart:math' as math;

import '../../data/models.dart';
import '../terrain/terrain_physics.dart';
import '../terrain/terrain_types.dart';
import 'types.dart';

double hypot(double x, double y) => math.sqrt(x * x + y * y);

bool enemies(Fighter a, Fighter b) =>
    a.id != b.id && (a.team == null || a.team != b.team);

/// Paint can travel from a to b: no tall obstacles in between.
bool clearLine(
  ArenaMap map,
  double x0,
  double y0,
  double x1,
  double y1,
  Terrain terrain,
) =>
    paintLine(terrain, x0, y0, x1, y1);

double clampV(double v, double a, double b) =>
    v < a ? a : (v > b ? b : v);