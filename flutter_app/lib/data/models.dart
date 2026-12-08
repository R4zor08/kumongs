import 'package:flutter/material.dart';

import 'ids.dart';

/// Source: `src/shared/splatik/data.ts` — Character
class Character {
  const Character({
    required this.id,
    required this.name,
    required this.species,
    required this.color,
    required this.dark,
    required this.light,
    required this.accent,
    required this.artAsset,
    required this.stage,
    required this.trait,
    required this.stats,
    required this.bars,
  });

  final CharId id;
  final String name;
  final String species;
  final Color color;
  final Color dark;
  final Color light;
  final Color accent;

  /// Bundled portrait path (e.g. assets/images/characters/mango_art.jpg).
  final String artAsset;
  final String stage;
  final String trait;
  final CharacterStats stats;
  final List<StatBar> bars;
}

class CharacterStats {
  const CharacterStats({
    required this.speed,
    required this.range,
    required this.fireRate,
    required this.health,
  });

  final double speed;
  final double range;
  final double fireRate;
  final double health;
}

class StatBar {
  const StatBar({required this.label, required this.value});

  final String label;
  final int value;
}

/// Source: `src/shared/splatik/data.ts` — ArenaMap obstacle rect
class Obstacle {
  const Obstacle({
    required this.kind,
    required this.x,
    required this.y,
    required this.w,
    required this.h,
  });

  final ObstacleKind kind;
  final double x;
  final double y;
  final double w;
  final double h;
}

class ArenaFrame {
  const ArenaFrame({required this.main, required this.trim});

  final Color main;
  final Color trim;
}

/// Source: `src/shared/splatik/data.ts` — ArenaMap
class ArenaMap {
  const ArenaMap({
    required this.id,
    required this.name,
    required this.description,
    required this.artAsset,
    required this.arenaAsset,
    required this.landmarks,
    required this.palette,
    required this.floor,
    required this.floorAlt,
    required this.pattern,
    required this.edge,
    required this.edgeKind,
    required this.frame,
    required this.obstacles,
  });

  final MapId id;
  final String name;
  final String description;

  /// Bundled preview art.
  final String artAsset;

  /// Bundled top-down arena floor.
  final String arenaAsset;
  final List<String> landmarks;
  final List<Color> palette;
  final Color floor;
  final Color floorAlt;
  final FloorPattern pattern;
  final Color edge;
  final EdgeKind edgeKind;
  final ArenaFrame frame;
  final List<Obstacle> obstacles;
}

/// Source: `src/shared/splatik/data.ts` — ModeInfo
class ModeInfo {
  const ModeInfo({
    required this.id,
    required this.name,
    required this.shortLabel,
    required this.rule,
    required this.target,
    required this.color,
  });

  final ModeId id;
  final String name;
  final String shortLabel;
  final String rule;
  final int target;
  final Color color;
}

class DifficultyInfo {
  const DifficultyInfo({
    required this.id,
    required this.name,
    required this.blurb,
    required this.color,
  });

  final Difficulty id;
  final String name;
  final String blurb;
  final Color color;
}

/// Source: `src/shared/splatik/data.ts` — MatchResult
class MatchResult {
  const MatchResult({
    required this.mode,
    required this.mapId,
    required this.duration,
    required this.winnerIds,
    required this.winnerLabel,
    required this.playerWon,
    required this.rows,
    this.teams,
  });

  final ModeId mode;
  final MapId mapId;
  final double duration;
  final List<CharId> winnerIds;
  final String winnerLabel;
  final bool playerWon;
  final TeamScore? teams;
  final List<MatchResultRow> rows;
}

class TeamScore {
  const TeamScore({required this.sun, required this.surf});

  final int sun;
  final int surf;
}

class MatchResultRow {
  const MatchResultRow({
    required this.id,
    required this.isPlayer,
    required this.tags,
    required this.splats,
    required this.shots,
    required this.hits,
    required this.kos,
    required this.place,
    this.team,
  });

  final CharId id;
  final bool isPlayer;
  final int tags;
  final int splats;
  final int shots;
  final int hits;
  final int kos;
  final int place;
  final Team? team;
}

/// Source: `src/shared/splatik/settings.ts`
class SplatikSettings {
  const SplatikSettings({
    required this.nickname,
    required this.favoriteChar,
    required this.graphics,
    required this.showFps,
    required this.master,
    required this.music,
    required this.sfx,
    required this.muted,
    required this.joystickSize,
    required this.buttonSize,
    required this.controlOpacity,
    required this.leftHanded,
    required this.reducedMotion,
    required this.readableText,
    required this.highContrast,
    required this.shapeMarkers,
    required this.haptics,
  });

  final String nickname;
  final CharId favoriteChar;
  final GraphicsPreset graphics;
  final bool showFps;
  final double master;
  final double music;
  final double sfx;
  final bool muted;
  final double joystickSize;
  final double buttonSize;
  final double controlOpacity;
  final bool leftHanded;
  final bool reducedMotion;
  final bool readableText;
  final bool highContrast;
  final bool shapeMarkers;

  /// Optional vibration on roll / lob / tag (mobile; no-op where unsupported).
  final bool haptics;

  SplatikSettings copyWith({
    String? nickname,
    CharId? favoriteChar,
    GraphicsPreset? graphics,
    bool? showFps,
    double? master,
    double? music,
    double? sfx,
    bool? muted,
    double? joystickSize,
    double? buttonSize,
    double? controlOpacity,
    bool? leftHanded,
    bool? reducedMotion,
    bool? readableText,
    bool? highContrast,
    bool? shapeMarkers,
    bool? haptics,
  }) {
    return SplatikSettings(
      nickname: nickname ?? this.nickname,
      favoriteChar: favoriteChar ?? this.favoriteChar,
      graphics: graphics ?? this.graphics,
      showFps: showFps ?? this.showFps,
      master: master ?? this.master,
      music: music ?? this.music,
      sfx: sfx ?? this.sfx,
      muted: muted ?? this.muted,
      joystickSize: joystickSize ?? this.joystickSize,
      buttonSize: buttonSize ?? this.buttonSize,
      controlOpacity: controlOpacity ?? this.controlOpacity,
      leftHanded: leftHanded ?? this.leftHanded,
      reducedMotion: reducedMotion ?? this.reducedMotion,
      readableText: readableText ?? this.readableText,
      highContrast: highContrast ?? this.highContrast,
      shapeMarkers: shapeMarkers ?? this.shapeMarkers,
      haptics: haptics ?? this.haptics,
    );
  }
}

const SplatikSettings defaultSettings = SplatikSettings(
  nickname: 'IslandAce',
  favoriteChar: CharId.mango,
  graphics: GraphicsPreset.auto,
  showFps: false,
  master: 0.8,
  music: 0.5,
  sfx: 0.8,
  muted: false,
  joystickSize: 1,
  buttonSize: 1,
  controlOpacity: 0.85,
  leftHanded: false,
  reducedMotion: false,
  readableText: false,
  highContrast: false,
  shapeMarkers: true,
  haptics: true,
);
