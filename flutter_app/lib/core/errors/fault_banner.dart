import 'package:flutter/foundation.dart';

import '../logging/diagnostic_journal.dart';
import 'user_messages.dart';

/// One-shot, privacy-safe banner queue for recoverable faults.
class FaultBanner extends ChangeNotifier {
  FaultBanner._();
  static final FaultBanner instance = FaultBanner._();

  String? _message;
  String? get message => _message;

  void show(String message) {
    final trimmed = message.trim();
    if (trimmed.isEmpty) return;
    _message = trimmed;
    DiagnosticJournal.instance.crumb('fault_banner');
    notifyListeners();
  }

  void showConnectionLost() => show(UserMessages.connectionLost);

  void showHostLeft() => show(UserMessages.hostLeft);

  void clear() {
    if (_message == null) return;
    _message = null;
    notifyListeners();
  }
}
