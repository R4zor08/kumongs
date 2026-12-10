import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/widgets.dart';

import '../data/settings_store.dart';

/// Audio façade. Preferences (mute / volumes) are live.
///
/// Plays bundled WAV clips generated from the web synth recipes
/// (`assets/audio/`). Uses `audioplayers` with a small SFX pool so rapid
/// presses do not backlog a single player.
class AudioService {
  AudioService(this._settings) {
    _settings.addListener(_onSettingsChanged);
  }

  final SettingsStore _settings;

  static const _sfxPoolSize = 6;
  static const _assetPrefix = 'audio';

  final List<AudioPlayer> _sfxPool = [];
  int _sfxIndex = 0;
  AudioPlayer? _music;
  bool _musicOn = false;
  bool _paused = false;
  bool _ready = false;
  DateTime? _lastSplatAt;
  DateTime? _lastHurtAt;

  double _gain(String kind) {
    final s = _settings.settings;
    if (s.muted || _paused) {
      return 0;
    }
    return s.master * (kind == 'music' ? s.music : s.sfx);
  }

  Future<void> unlock() async {
    if (_ready) return;
    // Skip platform channels when no Flutter binding (plain unit tests)
    // or under TestWidgetsFlutterBinding (widget/integration hosts).
    try {
      final binding = WidgetsBinding.instance;
      if (binding.runtimeType.toString().contains('Test')) {
        _ready = true;
        return;
      }
    } catch (_) {
      _ready = true;
      return;
    }
    try {
      for (var i = 0; i < _sfxPoolSize; i++) {
        final p = AudioPlayer();
        await p.setReleaseMode(ReleaseMode.stop);
        await p.setPlayerMode(PlayerMode.lowLatency);
        _sfxPool.add(p);
      }
      _music = AudioPlayer();
      await _music!.setReleaseMode(ReleaseMode.loop);
      unawaited(_applyVolumes());
    } catch (_) {
      for (final p in _sfxPool) {
        unawaited(p.dispose());
      }
      _sfxPool.clear();
      _music = null;
    }
    _ready = true;
  }

  void _onSettingsChanged() {
    unawaited(_applyVolumes());
    if (_gain('music') <= 0.001) {
      unawaited(_music?.pause() ?? Future<void>.value());
    } else if (_musicOn && !_paused) {
      unawaited(_music?.resume() ?? Future<void>.value());
    }
  }

  Future<void> _applyVolumes() async {
    final sfx = _gain('sfx').clamp(0.0, 1.0);
    final music = _gain('music').clamp(0.0, 1.0);
    for (final p in _sfxPool) {
      await p.setVolume(sfx);
    }
    await _music?.setVolume(music);
  }

  void _playSfx(String name) {
    if (_gain('sfx') <= 0.001) return;
    unawaited(_playSfxAsync(name));
  }

  Future<void> _playSfxAsync(String name) async {
    await unlock();
    if (_sfxPool.isEmpty || _gain('sfx') <= 0.001) return;
    final player = _sfxPool[_sfxIndex % _sfxPool.length];
    _sfxIndex++;
    try {
      await player.stop();
      await player.setVolume(_gain('sfx').clamp(0.0, 1.0));
      await player.play(AssetSource('$_assetPrefix/$name.wav'));
    } catch (_) {
      // Never crash gameplay on audio device quirks.
    }
  }

  void click() => _playSfx('click');

  void confirm() => _playSfx('confirm');

  void shoot() => _playSfx('shoot');

  void splat() {
    if (_gain('sfx') <= 0.001) return;
    final now = DateTime.now();
    if (_lastSplatAt != null &&
        now.difference(_lastSplatAt!) < const Duration(milliseconds: 45)) {
      return;
    }
    _lastSplatAt = now;
    _playSfx('splat');
  }

  void lob() => _playSfx('lob');

  void roll() => _playSfx('roll');

  void refill() => _playSfx('refill');

  void tag() => _playSfx('tag');

  void countdown({bool go = false}) =>
      _playSfx(go ? 'countdown_go' : 'countdown');

  void win() => _playSfx('win');

  void hurt() {
    if (_gain('sfx') <= 0.001) return;
    final now = DateTime.now();
    if (_lastHurtAt != null &&
        now.difference(_lastHurtAt!) < const Duration(milliseconds: 50)) {
      return;
    }
    _lastHurtAt = now;
    _playSfx('hurt');
  }

  /// Idempotent — safe to call on every menu enter.
  void startMusic() {
    if (_gain('music') <= 0.001) return;
    if (_musicOn) return;
    _musicOn = true;
    unawaited(_startMusicAsync());
  }

  Future<void> _startMusicAsync() async {
    await unlock();
    if (!_musicOn || _music == null) return;
    final vol = _gain('music');
    if (vol <= 0.001) {
      _musicOn = false;
      return;
    }
    try {
      await _music!.stop();
      await _music!.setVolume(vol.clamp(0.0, 1.0));
      await _music!.play(AssetSource('$_assetPrefix/music_loop.wav'));
    } catch (_) {
      _musicOn = false;
    }
  }

  void stopMusic() {
    if (!_musicOn) return;
    _musicOn = false;
    unawaited(_music?.stop() ?? Future<void>.value());
  }

  bool get isMusicPlaying => _musicOn;

  void pauseAll() {
    if (_paused) return;
    _paused = true;
    unawaited(_music?.pause() ?? Future<void>.value());
    for (final p in _sfxPool) {
      unawaited(p.pause());
    }
  }

  void resumeAll() {
    if (!_paused) return;
    _paused = false;
    if (_musicOn && _gain('music') > 0.001) {
      unawaited(_music?.resume() ?? Future<void>.value());
    }
  }

  bool get isPaused => _paused;

  Future<void> dispose() async {
    _settings.removeListener(_onSettingsChanged);
    for (final p in _sfxPool) {
      await p.dispose();
    }
    _sfxPool.clear();
    await _music?.dispose();
    _music = null;
    _ready = false;
  }
}
