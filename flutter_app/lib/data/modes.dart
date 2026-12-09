import 'package:flutter/material.dart';

import 'ids.dart';
import 'models.dart';

/// Source of truth: `src/shared/splatik/data.ts` — MODES / DIFFICULTIES / TIPS
const List<ModeInfo> modes = [
  ModeInfo(
    id: ModeId.tagRush,
    name: 'Tag Rush',
    shortLabel: 'Free-for-all',
    rule: 'First to 7 tags. Respawns on.',
    target: 7,
    color: Color(0xFFFFB800),
  ),
  ModeInfo(
    id: ModeId.lastSplash,
    name: 'Last Splash',
    shortLabel: 'One life each',
    rule: 'Last one standing wins.',
    target: 0,
    color: Color(0xFFFF529C),
  ),
  ModeInfo(
    id: ModeId.duoDash,
    name: 'Duo Dash',
    shortLabel: 'Sun vs Surf',
    rule: 'Teams of two. First team to 12 tags.',
    target: 12,
    color: Color(0xFF00BFFF),
  ),
  ModeInfo(
    id: ModeId.onePop,
    name: 'One Pop',
    shortLabel: 'One hit tags',
    rule: 'Every hit is a tag. First to 7.',
    target: 7,
    color: Color(0xFF42E0B1),
  ),
];

ModeInfo modeById(ModeId id) =>
    modes.firstWhere((m) => m.id == id, orElse: () => modes.first);

const List<DifficultyInfo> difficulties = [
  DifficultyInfo(
    id: Difficulty.easy,
    name: 'Easy',
    blurb: 'Slow reactions, simpler bots',
    color: Color(0xFF42E0B1),
  ),
  DifficultyInfo(
    id: Difficulty.normal,
    name: 'Normal',
    blurb: 'A fair and balanced fight',
    color: Color(0xFFFFB800),
  ),
  DifficultyInfo(
    id: Difficulty.hard,
    name: 'Hard',
    blurb: 'Sharp aim and smarter moves',
    color: Color(0xFFFF8A3D),
  ),
  DifficultyInfo(
    id: Difficulty.insane,
    name: 'Insane',
    blurb: 'Fast reactions, ruthless bots',
    color: Color(0xFFFF529C),
  ),
];

const List<String> tips = [
  'Rolling makes you untouchable for a split second. Roll through a lob!',
  'Out of paint? Refill behind cover. You move slowly while refilling.',
  'Lobs arc over obstacles and splash everyone in the zone.',
  'In Duo Dash, paint never hurts your teammate.',
  'Ube can take five splats. Everyone else goes down in four.',
  'In One Pop, a single splat is a tag. Keep moving!',
];
