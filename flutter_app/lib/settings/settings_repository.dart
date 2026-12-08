import 'package:shared_preferences/shared_preferences.dart';

import '../core/errors/fault_banner.dart';
import '../core/errors/user_messages.dart';
import '../core/logging/app_logger.dart';
import '../core/logging/diagnostic_journal.dart';
import '../data/ids.dart';
import '../data/models.dart';
import '../data/settings_store.dart';

/// Persists settings with SharedPreferences (native replacement for `localStorage`).
class SettingsRepository {
  SettingsRepository(this._prefs);

  final SharedPreferences _prefs;
  static const _key = 'splatik.settings.v1';

  /// True when the last [loadStore] healed a corrupt blob.
  bool healedCorrupt = false;

  static Future<SettingsRepository> open() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return SettingsRepository(prefs);
    } catch (e, st) {
      appLog.e('SharedPreferences unavailable', e, st);
      DiagnosticJournal.instance.crumb('settings_prefs_unavailable');
      FaultBanner.instance.show(UserMessages.settingsUnavailable);
      rethrow;
    }
  }

  SettingsStore loadStore() {
    healedCorrupt = false;
    final raw = _prefs.getString(_key);
    if (raw == null) {
      return SettingsStore();
    }
    try {
      return SettingsStore(initial: _decode(raw));
    } catch (e, st) {
      appLog.w('Settings decode failed; healing defaults', e, st);
      DiagnosticJournal.instance.crumb('settings_corrupt_healed');
      healedCorrupt = true;
      // Rewrite disk so the bad blob cannot brick later launches.
      _prefs.setString(_key, _encode(defaultSettings));
      FaultBanner.instance.show(UserMessages.settingsCorrupt);
      return SettingsStore();
    }
  }

  Future<void> save(SplatikSettings s) async {
    try {
      await _prefs.setString(_key, _encode(_sanitize(s)));
    } catch (e, st) {
      appLog.w('Failed to persist settings', e, st);
      DiagnosticJournal.instance.crumb('settings_save_failed');
    }
  }

  /// Clears persisted settings (tests / recovery).
  Future<void> clearPersisted() async {
    await _prefs.remove(_key);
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
    if (raw.contains('\u0000') || raw.length > 8000) {
      throw const FormatException('settings blob invalid');
    }
    final map = <String, String>{};
    for (final part in raw.split('&')) {
      final i = part.indexOf('=');
      if (i <= 0) continue;
      map[part.substring(0, i)] = Uri.decodeComponent(part.substring(i + 1));
    }
    // Require at least one known key — garbage strings fail closed.
    if (!map.containsKey('nickname') && !map.containsKey('graphics')) {
      throw const FormatException('settings missing required keys');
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

    return _sanitize(
      defaultSettings.copyWith(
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
      ),
    );
  }

  SplatikSettings _sanitize(SplatikSettings s) {
    String nick = s.nickname.trim();
    if (nick.isEmpty) nick = defaultSettings.nickname;
    if (nick.length > 24) nick = nick.substring(0, 24);
    double clamp01(double v) => v.clamp(0.0, 1.0);
    double clampSize(double v) => v.clamp(0.5, 2.0);
    return s.copyWith(
      nickname: nick,
      master: clamp01(s.master),
      music: clamp01(s.music),
      sfx: clamp01(s.sfx),
      joystickSize: clampSize(s.joystickSize),
      buttonSize: clampSize(s.buttonSize),
      controlOpacity: clamp01(s.controlOpacity),
    );
  }
}
