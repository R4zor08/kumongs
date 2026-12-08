import 'package:flutter/services.dart';

import '../logging/app_logger.dart';
import 'platform_info.dart';
import 'window_service.dart';

/// Applies platform display rules from the migration requirements.
Future<void> configurePlatformDisplay({
  WindowService windowService = const WindowService(),
}) async {
  if (PlatformInfo.isAndroid) {
    await reapplyImmersiveDisplay();
    appLog.i('Android landscape + immersive sticky enabled');
  } else if (PlatformInfo.isWindows) {
    await SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    await windowService.configure();
  } else {
    appLog.i('Display config default for ${PlatformInfo.label}');
  }
}

/// Re-apply landscape + immersive sticky (call on app resume after shade/recents).
Future<void> reapplyImmersiveDisplay() async {
  if (!PlatformInfo.isAndroid) return;
  try {
    await SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  } catch (_) {
    // Binding / platform channel unavailable in some unit-test hosts.
  }
}
