import 'bootstrap.dart';
import 'core/errors/error_handlers.dart';
import 'core/errors/fault_banner.dart';
import 'core/errors/user_messages.dart';
import 'core/logging/app_logger.dart';
import 'core/logging/diagnostic_journal.dart';

Future<void> main() async {
  runGuarded(() {
    bootstrap().catchError((Object error, StackTrace stack) {
      DiagnosticJournal.instance.crumb('bootstrap_failed');
      appLog.e('Bootstrap failed', error, stack);
      FaultBanner.instance.show(UserMessages.bootFailed);
    });
  });
}
