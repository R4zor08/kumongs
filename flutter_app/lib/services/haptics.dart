import 'package:flutter/services.dart';

import '../data/settings_store.dart';
import 'app_services.dart';

/// Optional light vibration (Android / supported devices). No-op when disabled.
void matchHaptic({bool heavy = false}) {
  final s = AppServices.instance.settingsStore.settings;
  if (!s.haptics || s.reducedMotion) return;
  if (heavy) {
    HapticFeedback.mediumImpact();
  } else {
    HapticFeedback.lightImpact();
  }
}

/// Convenience for settings-aware callers without importing AppServices.
void matchHapticFrom(SettingsStore store, {bool heavy = false}) {
  final s = store.settings;
  if (!s.haptics || s.reducedMotion) return;
  if (heavy) {
    HapticFeedback.mediumImpact();
  } else {
    HapticFeedback.lightImpact();
  }
}
