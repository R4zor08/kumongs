import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';

import 'diagnostic_journal.dart';

/// Centralized logging for SPLATIK (replaces ad-hoc `console.*` usage).
final AppLogger appLog = AppLogger._();

class AppLogger {
  AppLogger._()
    : _log = Logger(
        level: kReleaseMode ? Level.warning : Level.debug,
        printer: PrettyPrinter(
          methodCount: 0,
          errorMethodCount: 6,
          lineLength: 100,
          colors: false,
          printEmojis: false,
        ),
      );

  final Logger _log;

  void d(String message, [Object? error, StackTrace? stack]) {
    if (kReleaseMode) return;
    _log.d(message, error: error, stackTrace: stack);
  }

  void i(String message, [Object? error, StackTrace? stack]) {
    DiagnosticJournal.instance.logLine('I', message);
    if (kReleaseMode) return;
    _log.i(message, error: error, stackTrace: stack);
  }

  void w(String message, [Object? error, StackTrace? stack]) {
    DiagnosticJournal.instance.logLine('W', message);
    _log.w(message, error: error, stackTrace: stack);
  }

  void e(String message, [Object? error, StackTrace? stack]) {
    DiagnosticJournal.instance.logLine('E', message);
    if (error != null) {
      DiagnosticJournal.instance.logLine('E', error.toString());
    }
    _log.e(message, error: error, stackTrace: stack);
  }
}
