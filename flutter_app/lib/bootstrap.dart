import 'package:flutter/widgets.dart';

import 'app.dart';
import 'core/build_info.dart';
import 'core/errors/error_handlers.dart';
import 'core/logging/app_logger.dart';
import 'core/logging/diagnostic_journal.dart';
import 'core/platform/display_config.dart';
import 'core/routing/app_router.dart';
import 'services/app_services.dart';

/// Single entry bootstrap shared by Android and Windows.
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  installErrorHandlers();
  DiagnosticJournal.instance.markStarted();
  appLog.i('SPLATIK bootstrap starting $kAppBuildLabel');

  await configurePlatformDisplay();
  final services = await AppServices.initialize();
  final router = createAppRouter();

  // Do not log nickname (beta privacy).
  appLog.i(
    'Bootstrap complete graphics=${services.settingsStore.settings.graphics.name}',
  );
  runApp(SplatikApp(router: router));
}
