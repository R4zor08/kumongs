import 'package:flutter/material.dart';

import '../assets/asset_paths.dart';
import 'ids.dart';
import 'models.dart';

/// Source of truth: `src/shared/splatik/data.ts` — CHARACTERS
final List<Character> characters = [
  Character(
    id: CharId.mango,
    name: 'MANGO',
    species: 'Golden Gecko',
    color: Color(0xFFFFB800),
    dark: Color(0xFFC86A00),
    light: Color(0xFFFFE27A),
    accent: Color(0xFF1FB5A5),
    artAsset: AssetPaths.characterArt(CharId.mango),
    stage: 'Golden Grove',
    trait: 'Fastest on his feet. Darts in, splats, darts out.',
    stats: CharacterStats(speed: 310, range: 470, fireRate: 0.26, health: 100),
    bars: [
      StatBar(label: 'Speed', value: 5),
      StatBar(label: 'Range', value: 3),
      StatBar(label: 'Fire rate', value: 3),
      StatBar(label: 'Toughness', value: 3),
    ],
  ),
  Character(
    id: CharId.tiki,
    name: 'TIKI',
    species: 'Tropical Bird',
    color: Color(0xFF00BFFF),
    dark: Color(0xFF0067B8),
    light: Color(0xFF8FE6FF),
    accent: Color(0xFFFF7900),
    artAsset: AssetPaths.characterArt(CharId.tiki),
    stage: 'Surf Deck',
    trait: 'Longest paint range. Picks off rivals from afar.',
    stats: CharacterStats(speed: 280, range: 600, fireRate: 0.3, health: 100),
    bars: [
      StatBar(label: 'Speed', value: 4),
      StatBar(label: 'Range', value: 5),
      StatBar(label: 'Fire rate', value: 2),
      StatBar(label: 'Toughness', value: 3),
    ],
  ),
  Character(
    id: CharId.miso,
    name: 'MISO',
    species: 'Floral Cat',
    color: Color(0xFFFF529C),
    dark: Color(0xFFB5165F),
    light: Color(0xFFFFB3D3),
    accent: Color(0xFFFFB800),
    artAsset: AssetPaths.characterArt(CharId.miso),
    stage: 'Hibiscus Garden',
    trait: 'Rapid sprayer. Floods close range with petals of paint.',
    stats: CharacterStats(speed: 290, range: 420, fireRate: 0.18, health: 100),
    bars: [
      StatBar(label: 'Speed', value: 4),
      StatBar(label: 'Range', value: 2),
      StatBar(label: 'Fire rate', value: 5),
      StatBar(label: 'Toughness', value: 3),
    ],
  ),
  Character(
    id: CharId.ube,
    name: 'UBE',
    species: 'Hermit Crab',
    color: Color(0xFFA855F7),
    dark: Color(0xFF5B21B6),
    light: Color(0xFFD8B4FE),
    accent: Color(0xFFFFB800),
    artAsset: AssetPaths.characterArt(CharId.ube),
    stage: 'Crystal Grotto',
    trait: 'Tough shell. Takes one more hit than anyone else.',
    stats: CharacterStats(speed: 255, range: 480, fireRate: 0.28, health: 125),
    bars: [
      StatBar(label: 'Speed', value: 2),
      StatBar(label: 'Range', value: 3),
      StatBar(label: 'Fire rate', value: 3),
      StatBar(label: 'Toughness', value: 5),
    ],
  ),
];

Character charById(CharId id) =>
    characters.firstWhere((c) => c.id == id, orElse: () => characters.first);

