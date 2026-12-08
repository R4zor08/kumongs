/// Runtime graphics quality resolved from [GraphicsPreset].
/// Visual/FX cost only — does not change damage, cooldowns, or win rules.
library;

import 'dart:ui' show FilterQuality;

import '../../data/ids.dart';

class GraphicsQuality {
  const GraphicsQuality({
    required this.tier,
    required this.lite,
    required this.maxParticles,
    required this.maxFloaters,
    required this.filterQuality,
    required this.usePaintSaveLayer,
    required this.detailedFloaters,
    required this.cullEntities,
    required this.maxCatchUpSteps,
    required this.renderScale,
  });

  final GraphicsPreset tier;
  final bool lite;
  final int maxParticles;
  final int maxFloaters;
  final FilterQuality filterQuality;
  final bool usePaintSaveLayer;
  final bool detailedFloaters;
  final bool cullEntities;
  final int maxCatchUpSteps;

  /// Multiplier applied to Flame game resolution (1.0 = native).
  final double renderScale;

  static const high = GraphicsQuality(
    tier: GraphicsPreset.high,
    lite: false,
    maxParticles: 96,
    maxFloaters: 24,
    filterQuality: FilterQuality.high,
    // Phase 13: tint via clipped saveLayer in renderer (not full-arena by default).
    usePaintSaveLayer: true,
    detailedFloaters: true,
    cullEntities: true,
    maxCatchUpSteps: 5,
    renderScale: 1.0,
  );

  static const balanced = GraphicsQuality(
    tier: GraphicsPreset.balanced,
    lite: false,
    maxParticles: 56,
    maxFloaters: 16,
    filterQuality: FilterQuality.medium,
    usePaintSaveLayer: true,
    detailedFloaters: true,
    cullEntities: true,
    maxCatchUpSteps: 4,
    renderScale: 0.92,
  );

  static const battery = GraphicsQuality(
    tier: GraphicsPreset.battery,
    lite: true,
    maxParticles: 28,
    maxFloaters: 8,
    filterQuality: FilterQuality.low,
    usePaintSaveLayer: false,
    detailedFloaters: false,
    cullEntities: true,
    maxCatchUpSteps: 3,
    renderScale: 0.8,
  );

  /// Resolves a stored preset. [GraphicsPreset.auto] starts at [high]
  /// and is adapted at runtime by [AutoGraphicsController].
  static GraphicsQuality resolve(GraphicsPreset preset) {
    switch (preset) {
      case GraphicsPreset.high:
        return high;
      case GraphicsPreset.balanced:
        return balanced;
      case GraphicsPreset.battery:
        return battery;
      case GraphicsPreset.auto:
        return high;
    }
  }

  int get rank {
    switch (tier) {
      case GraphicsPreset.battery:
        return 0;
      case GraphicsPreset.balanced:
        return 1;
      case GraphicsPreset.high:
      case GraphicsPreset.auto:
        return 2;
    }
  }

  static GraphicsQuality byRank(int rank) {
    if (rank <= 0) return battery;
    if (rank == 1) return balanced;
    return high;
  }
}

/// Adapts quality when the user selects Auto, based on recent FPS.
class AutoGraphicsController {
  AutoGraphicsController({this.enabled = false});

  bool enabled;
  GraphicsQuality current = GraphicsQuality.high;
  double _lowFor = 0;
  double _highFor = 0;

  void reset(GraphicsQuality initial) {
    current = initial;
    _lowFor = 0;
    _highFor = 0;
  }

  /// Call once per rendered frame with the latest FPS estimate and frame dt.
  GraphicsQuality tick({required double fps, required double dt}) {
    if (!enabled) return current;
    if (fps <= 0) return current;

    if (fps < 50) {
      _lowFor += dt;
      _highFor = 0;
    } else if (fps > 57) {
      _highFor += dt;
      _lowFor = 0;
    } else {
      _lowFor = 0;
      _highFor = 0;
    }

    if (_lowFor >= 1.5 && current.rank > 0) {
      current = GraphicsQuality.byRank(current.rank - 1);
      _lowFor = 0;
      _highFor = 0;
    } else if (_highFor >= 6 && current.rank < 2) {
      current = GraphicsQuality.byRank(current.rank + 1);
      _lowFor = 0;
      _highFor = 0;
    }
    return current;
  }

  /// Immediate step-down under OS memory pressure / thermal stress (Phase 17).
  GraphicsQuality forceDown() {
    if (current.rank > 0) {
      current = GraphicsQuality.byRank(current.rank - 1);
    } else {
      current = GraphicsQuality.battery;
    }
    _lowFor = 0;
    _highFor = 0;
    return current;
  }
}
