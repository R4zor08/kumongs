import 'package:flutter/material.dart';

/// Brand palette from `src/gw67ranxf2aJfyHwDHE44D.prototype/index.css` `@theme`.
abstract final class SplatikColors {
  static const Color ink = Color(0xFF21182E);
  static const Color ink2 = Color(0xFF2E2140);
  static const Color ink3 = Color(0xFF3D2C55);
  static const Color gold = Color(0xFFFFB800);
  static const Color goldDark = Color(0xFFB86A00);
  static const Color orange = Color(0xFFFF7900);
  static const Color ocean = Color(0xFF00BFFF);
  static const Color pink = Color(0xFFFF529C);
  static const Color crystal = Color(0xFFA855F7);
  static const Color mint = Color(0xFF42E0B1);
  static const Color cream = Color(0xFFFFF1D6);
  static const Color brown = Color(0xFF5A2A0C);
  static const Color danger = Color(0xFFFF4D5E);
}

/// Parses `#RRGGBB` / `#RGB` hex strings used throughout the original data files.
Color colorFromHex(String hex) {
  var value = hex.trim();
  if (value.startsWith('#')) {
    value = value.substring(1);
  }
  if (value.length == 3) {
    value = value.split('').map((c) => '$c$c').join();
  }
  if (value.length != 6) {
    return SplatikColors.cream;
  }
  return Color(int.parse(value, radix: 16) + 0xFF000000);
}

ThemeData buildSplatikTheme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: SplatikColors.ink,
    fontFamily: 'Nunito',
    colorScheme: const ColorScheme.dark(
      primary: SplatikColors.gold,
      secondary: SplatikColors.ocean,
      surface: SplatikColors.ink2,
      error: SplatikColors.danger,
      onPrimary: SplatikColors.ink,
      onSecondary: SplatikColors.ink,
      onSurface: SplatikColors.cream,
      onError: SplatikColors.cream,
    ),
  );
  return base.copyWith(
    textTheme: base.textTheme
        .apply(
          fontFamily: 'Nunito',
          bodyColor: SplatikColors.cream,
          displayColor: SplatikColors.cream,
        )
        .copyWith(
          displayLarge: const TextStyle(
            fontFamily: 'LilitaOne',
            fontWeight: FontWeight.w400,
            color: SplatikColors.cream,
          ),
          headlineMedium: const TextStyle(
            fontFamily: 'LilitaOne',
            fontWeight: FontWeight.w400,
            color: SplatikColors.gold,
          ),
          labelLarge: const TextStyle(
            fontFamily: 'LilitaOne',
            fontWeight: FontWeight.w400,
            color: SplatikColors.cream,
          ),
        ),
  );
}
