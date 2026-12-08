import 'package:shared_preferences/shared_preferences.dart';

import '../core/logging/app_logger.dart';
import '../data/ids.dart';
import '../data/models.dart';
import '../data/settings_store.dart';

/// Persists settings with SharedPreferences (native replacement for `localStorage`).
class SettingsRepository {
  SettingsRepository(this._prefs);

  final SharedPreferences _prefs;
  static const _key = 'splatik.settings.v1';

  static Future<SettingsRepository> open() async {
    final prefs = await SharedPreferences.getInstance();
    return SettingsRepository(prefs);
  }

  SettingsStore loadStore() {
    final raw = _prefs.getString(_key);
    if (raw == null) {
      return SettingsStore();
    }
    try {
      return SettingsStore(initial: _decode(raw));
    } catch (e, st) {
      appLog.w('Settings decode failed; using defaults', e, st);
      return SettingsStore();
    }
  }

  Future<void> save(SplatikSettings s) async {
    await _prefs.setString(_key, _encode(s));
  }

  String _encode(SplatikSettings s) {
    // Compact key=value form to avoid adding a JSON dependency in Phase 1.
    return [
      'nickname=${Uri.encodeComponent(s.nickname)}',
      'favoriteChar=${s.favoriteChar.name}',
      'graphics=${s.graphics.name}',
      'showFps=${s.showFps}',
      'master=${s.master}',
      'music=${s.music}',
      'sfx=${s.sfx}',
      'muted=${s.muted}',
      'joystickSize=${s.joystickSize}',
      'buttonSize=${s.buttonSize}',
      'controlOpacity=${s.controlOpacity}',
      'leftHanded=${s.leftHanded}',
      'reducedMotion=${s.reducedMotion}',
      'readableText=${s.readableText}',
      'highContrast=${s.highContrast}',
      'shapeMarkers=${s.shapeMarkers}',
      'haptics=${s.haptics}',
    ].join('&');
  }

  SplatikSettings _decode(String raw) {
    final map = <String, String>{};
    for (final part in raw.split('&')) {
      final i = part.indexOf('=');
      if (i <= 0) continue;
      map[part.substring(0, i)] = Uri.decodeComponent(part.substring(i + 1));
    }
    CharId char = CharId.mango;
    for (final c in CharId.values) {
      if (c.name == map['favoriteChar']) char = c;
    }
    GraphicsPreset graphics = GraphicsPreset.auto;
    for (final g in GraphicsPreset.values) {
      if (g.name == map['graphics']) graphics = g;
    }
    double d(String k, double fallback) =>
        double.tryParse(map[k] ?? '') ?? fallback;
    bool b(String k, bool fallback) =>
        map[k] == null ? fallback : map[k] == 'true';

    return defaultSettings.copyWith(
      nickname: map['nickname'] ?? defaultSettings.nickname,
      favoriteChar: char,
      graphics: graphics,
      showFps: b('showFps', defaultSettings.showFps),
      master: d('master', defaultSettings.master),
      music: d('music', defaultSettings.music),
      sfx: d('sfx', defaultSettings.sfx),
      muted: b('muted', defaultSettings.muted),
      joystickSize: d('joystickSize', defaultSettings.joystickSize),
      buttonSize: d('buttonSize', defaultSettings.buttonSize),
      controlOpacity: d('controlOpacity', defaultSettings.controlOpacity),
      leftHanded: b('leftHanded', defaultSettings.leftHanded),
      reducedMotion: b('reducedMotion', defaultSettings.reducedMotion),
      readableText: b('readableText', defaultSettings.readableText),
      highContrast: b('highContrast', defaultSettings.highContrast),
      shapeMarkers: b('shapeMarkers', defaultSettings.shapeMarkers),
      haptics: b('haptics', defaultSettings.haptics),
    );
  }
}
