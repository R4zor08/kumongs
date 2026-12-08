import 'package:flutter/foundation.dart';

import 'models.dart';

/// In-memory settings store matching `src/shared/splatik/settings.ts` behavior.
class SettingsStore extends ChangeNotifier {
  SettingsStore({SplatikSettings? initial})
    : _state = initial ?? defaultSettings;

  SplatikSettings _state;

  SplatikSettings get settings => _state;

  void update(SplatikSettings Function(SplatikSettings current) patch) {
    _state = patch(_state);
    notifyListeners();
  }

  void updateFields(SplatikSettings next) {
    _state = next;
    notifyListeners();
  }

  void reset() => updateFields(defaultSettings);

  void Function() subscribe(void Function() listener) {
    addListener(listener);
    return () => removeListener(listener);
  }
}
