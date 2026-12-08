import 'package:flutter/material.dart';

import '../theme.dart';

/// Arcade button / round button face gradients from `ui.tsx` TONES.
enum ArcadeTone { gold, mint, blue, red, pink, purple }

class ToneStyle {
  const ToneStyle({required this.face, required this.rim});

  final Gradient face;
  final Color rim;
}

abstract final class SplatikTones {
  static const Map<ArcadeTone, ToneStyle> all = {
    ArcadeTone.gold: ToneStyle(
      face: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFD54A), Color(0xFFFFB800), Color(0xFFFF8A00)],
        stops: [0.0, 0.55, 1.0],
      ),
      rim: Color(0xFFB85A00),
    ),
    ArcadeTone.mint: ToneStyle(
      face: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF7DF5CF), Color(0xFF42E0B1), Color(0xFF1BB88A)],
        stops: [0.0, 0.55, 1.0],
      ),
      rim: Color(0xFF0B7356),
    ),
    ArcadeTone.blue: ToneStyle(
      face: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF6EE0FF), Color(0xFF00BFFF), Color(0xFF0090E0)],
        stops: [0.0, 0.55, 1.0],
      ),
      rim: Color(0xFF005391),
    ),
    ArcadeTone.red: ToneStyle(
      face: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFF8C96), Color(0xFFFF4D5E), Color(0xFFE02A40)],
        stops: [0.0, 0.55, 1.0],
      ),
      rim: Color(0xFF861226),
    ),
    ArcadeTone.pink: ToneStyle(
      face: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFF8CC0), Color(0xFFFF529C), Color(0xFFE5307E)],
        stops: [0.0, 0.55, 1.0],
      ),
      rim: Color(0xFF8E1450),
    ),
    ArcadeTone.purple: ToneStyle(
      face: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF5A437A), Color(0xFF3D2C55), Color(0xFF2E2140)],
        stops: [0.0, 0.6, 1.0],
      ),
      rim: Color(0xFF130D1C),
    ),
  };

  static ToneStyle of(ArcadeTone tone) => all[tone]!;
}

/// Glossy PLAY button gradient (brown rim) from `GlossyPlayButton`.
abstract final class PlayButtonStyle {
  static const Gradient face = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFFFFE27A),
      Color(0xFFFFB800),
      Color(0xFFFF9500),
      Color(0xFFFF7900),
    ],
    stops: [0.0, 0.48, 0.8, 1.0],
  );
  static const Color rim = Color(0xFFC25400);
  static const Color border = SplatikColors.brown;
  static const Color drop = SplatikColors.brown;
}
