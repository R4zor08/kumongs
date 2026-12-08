import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

import '../../core/constants.dart';
import '../logging/app_logger.dart';
import 'platform_info.dart';

/// Desktop window management (Windows). No-ops on Android.
///
/// Uses window_manager 0.5.x — 0.6.x nativeapi builds failed on this machine's
/// Windows SDK (Gdiplus min/max macro conflicts).
class WindowService {
  const WindowService();

  Future<void> configure() async {
    if (!PlatformInfo.isWindows) {
      appLog.i('WindowService skipped on ${PlatformInfo.label}');
      return;
    }

    await windowManager.ensureInitialized();
    const options = WindowOptions(
      size: Size(designWidth, designHeight),
      minimumSize: Size(960, 540),
      center: true,
      backgroundColor: Colors.transparent,
      skipTaskbar: false,
      titleBarStyle: TitleBarStyle.normal,
      title: 'SPLATIK',
    );
    await windowManager.waitUntilReadyToShow(options, () async {
      await windowManager.show();
      await windowManager.focus();
      appLog.i(
        'Windows window ready ${designWidth.toInt()}x${designHeight.toInt()}',
      );
    });
  }

  Future<void> setSize(Size size) async {
    if (!PlatformInfo.isWindows) {
      return;
    }
    await windowManager.setSize(size);
  }

  Future<void> toggleFullscreen() async {
    if (!PlatformInfo.isWindows) {
      return;
    }
    final full = await windowManager.isFullScreen();
    await windowManager.setFullScreen(!full);
    appLog.i('Windows fullscreen=${!full}');
  }

  Future<bool> isFullscreen() async {
    if (!PlatformInfo.isWindows) {
      return false;
    }
    return windowManager.isFullScreen();
  }
}
