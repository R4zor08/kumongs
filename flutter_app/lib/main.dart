import 'bootstrap.dart';
import 'core/errors/error_handlers.dart';

Future<void> main() async {
  runGuarded(() {
    bootstrap().catchError((Object error, StackTrace stack) {
      // Logged by zone / Flutter handlers; keep process alive messaging clear.
    });
  });
}
