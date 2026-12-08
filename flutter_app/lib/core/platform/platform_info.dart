import 'package:flutter/foundation.dart';

/// Shared platform detection for Android / Windows (and others during tests).
abstract final class PlatformInfo {
  static bool get isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static bool get isWindows =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

  static bool get isDesktop =>
      isWindows ||
      (!kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.linux ||
              defaultTargetPlatform == TargetPlatform.macOS));

  static bool get isMobile =>
      isAndroid || (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS);

  static String get label {
    if (kIsWeb) return 'web';
    return defaultTargetPlatform.name;
  }
}
