import 'dart:async';

import 'package:flutter/foundation.dart';

import '../logging/app_logger.dart';
import '../logging/diagnostic_journal.dart';
import 'app_error.dart';

/// Installs Flutter + zone error hooks. Call once during bootstrap.
void installErrorHandlers() {
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    DiagnosticJournal.instance.crumb('flutter_error');
    appLog.e(
      'FlutterError: ${details.exceptionAsString()}',
      details.exception,
      details.stack,
    );
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    DiagnosticJournal.instance.crumb('platform_error');
    appLog.e('Uncaught platform error', error, stack);
    return true;
  };
}

/// Runs [body] inside a guarded zone so async errors are logged.
void runGuarded(void Function() body) {
  runZonedGuarded(body, (error, stack) {
    if (error is AppError) {
      appLog.e(error.message, error.cause ?? error, error.stackTrace ?? stack);
    } else {
      appLog.e('Uncaught zone error', error, stack);
    }
  });
}
