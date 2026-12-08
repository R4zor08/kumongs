import '../data/settings_store.dart';

/// Audio façade. Preferences (mute / volumes) are live.
///
/// Playback remains a no-op while `flame_audio` is blocked on this Windows
/// toolchain (C++20). Call sites still honor mute/volume gates and Phase 16
/// lifecycle / de-dupe rules so real synth can plug in safely.
/// Stub methods intentionally do not emit debug logs (Phase 20 cleanup).
class AudioService {
  AudioService(this._settings);

  final SettingsStore _settings;

  bool _musicOn = false;
  DateTime? _lastSplatAt;
  DateTime? _lastHurtAt;

  double _gain(String kind) {
    final s = _settings.settings;
    if (s.muted) {
      return 0;
    }
    return s.master * (kind == 'music' ? s.music : s.sfx);
  }

  Future<void> unlock() async {}

  void click() {
    if (_gain('sfx') <= 0.001) {
      return;
    }
  }

  void confirm() {
    if (_gain('sfx') <= 0.001) {
      return;
    }
  }

  void shoot() {
    if (_gain('sfx') <= 0.001) {
      return;
    }
  }

  void splat() {
    if (_gain('sfx') <= 0.001) {
      return;
    }
    final now = DateTime.now();
    if (_lastSplatAt != null &&
        now.difference(_lastSplatAt!) < const Duration(milliseconds: 45)) {
      return;
    }
    _lastSplatAt = now;
  }

  void lob() {
    if (_gain('sfx') <= 0.001) {
      return;
    }
  }

  void roll() {
    if (_gain('sfx') <= 0.001) {
      return;
    }
  }

  void refill() {
    if (_gain('sfx') <= 0.001) {
      return;
    }
  }

  void tag() {
    if (_gain('sfx') <= 0.001) {
      return;
    }
  }

  /// Countdown tick (`go: false`) or SPLAT! beat (`go: true`).
  void countdown({bool go = false}) {
    if (_gain('sfx') <= 0.001) {
      return;
    }
    // Parameter retained for future synth routing (tick vs go beat).
    if (go) {
      return;
    }
  }

  void win() {
    if (_gain('sfx') <= 0.001) {
      return;
    }
  }

  void hurt() {
    if (_gain('sfx') <= 0.001) {
      return;
    }
    final now = DateTime.now();
    if (_lastHurtAt != null &&
        now.difference(_lastHurtAt!) < const Duration(milliseconds: 50)) {
      return;
    }
    _lastHurtAt = now;
  }

  /// Idempotent — safe to call on every main-menu enter.
  void startMusic() {
    if (_gain('music') <= 0.001) {
      return;
    }
    if (_musicOn) {
      return;
    }
    _musicOn = true;
  }

  void stopMusic() {
    if (!_musicOn) {
      return;
    }
    _musicOn = false;
  }

  bool get isMusicPlaying => _musicOn;

  bool _paused = false;

  /// App background — stub-safe pause (Phase 17). Real synth should halt voices.
  void pauseAll() {
    if (_paused) return;
    _paused = true;
  }

  void resumeAll() {
    if (!_paused) return;
    _paused = false;
  }

  bool get isPaused => _paused;
}
