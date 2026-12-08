import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../logging/app_logger.dart';
import '../logging/diagnostic_journal.dart';
import 'app_error.dart';
import 'fault_banner.dart';
import 'user_messages.dart';

bool _handlersInstalled = false;

/// Installs Flutter + zone error hooks. Call once during bootstrap.
void installErrorHandlers() {
  if (_handlersInstalled) return;
  _handlersInstalled = true;

  ErrorWidget.builder = (details) {
    DiagnosticJournal.instance.crumb('error_widget');
    appLog.e(
      'ErrorWidget: ${details.exceptionAsString()}',
      details.exception,
      details.stack,
    );
    return const _SafeErrorFallback();
  };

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
    FaultBanner.instance.show(UserMessages.unexpected);
    return true;
  };
}

/// Runs [body] inside a guarded zone so async errors are logged.
void runGuarded(void Function() body) {
  runZonedGuarded(body, (error, stack) {
    DiagnosticJournal.instance.crumb('zone_error');
    if (error is AppError) {
      appLog.e(error.message, error.cause ?? error, error.stackTrace ?? stack);
      FaultBanner.instance.show(
        error.message.isNotEmpty ? error.message : UserMessages.unexpected,
      );
    } else {
      appLog.e('Uncaught zone error', error, stack);
      FaultBanner.instance.show(UserMessages.unexpected);
    }
  });
}

/// Minimal non-PII widget tree when a build throws.
class _SafeErrorFallback extends StatelessWidget {
  const _SafeErrorFallback();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: Color(0xFF21182E),
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            UserMessages.unexpected,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFFFFF6E8),
              fontSize: 16,
              decoration: TextDecoration.none,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
