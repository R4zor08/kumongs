import 'dart:async';

import '../assets/asset_manager.dart';
import '../core/errors/fault_banner.dart';
import '../core/logging/app_logger.dart';
import '../data/settings_store.dart';
import '../networking/networking.dart';
import '../settings/settings_repository.dart';
import '../state/splatik_session.dart';
import 'audio_service.dart';

/// Process-wide services created during bootstrap.
class AppServices {
  AppServices({
    required this.settingsStore,
    required this.settingsRepository,
    required this.assets,
    required this.session,
    required this.audio,
    required this.room,
  });

  final SettingsStore settingsStore;
  final SettingsRepository settingsRepository;
  final AssetManager assets;
  final SplatikSession session;
  final AudioService audio;
  final RoomSession room;

  static AppServices? _instance;
  static bool get isInitialized => _instance != null;
  static AppServices get instance {
    final value = _instance;
    if (value == null) {
      throw StateError('AppServices not initialized');
    }
    return value;
  }

  static Future<AppServices> initialize({
    bool force = false,
    bool preloadAssets = true,
  }) async {
    if (_instance != null && !force) {
      return _instance!;
    }
    final repo = await SettingsRepository.open();
    final store = repo.loadStore();
    store.subscribe(() {
      repo.save(store.settings).catchError((Object e, StackTrace st) {
        appLog.w('Failed to persist settings', e, st);
      });
    });
    final assets = AssetManager();
    final missing = await assets.verifyBundlePresence();
    if (missing.isNotEmpty) {
      appLog.e('Missing bundled assets (${missing.length}): $missing');
    }
    if (preloadAssets) {
      await assets.preloadMenu();
    }
    final session = SplatikSession(settingsStore: store);
    final audio = AudioService(store);
    // Warm SFX/music players so first menu click is not hitching.
    // Fire-and-forget: never block bootstrap on audio device quirks / tests.
    unawaited(audio.unlock());
    final room = RoomSession();
    final services = AppServices(
      settingsStore: store,
      settingsRepository: repo,
      assets: assets,
      session: session,
      audio: audio,
      room: room,
    );
    _instance = services;
    // Privacy: never log nickname (Phase 18/23).
    appLog.i(
      'AppServices ready (assetsCached=${assets.cachedCount}, '
      'missing=${assets.missing.length})',
    );
    return services;
  }

  /// Leave LAN transport then reset session context (Phase 15 — no leaked ping timers).
  ///
  /// [reason] is a non-PII user message shown via [FaultBanner] when leaving due to faults.
  static Future<void> leaveLanFully({String? route, String? reason}) async {
    final services = instance;
    await services.room.leaveRoom(reason: reason);
    final banner = (reason != null && reason.trim().isNotEmpty)
        ? reason.trim()
        : services.room.lastDisconnectReason;
    if (banner.isNotEmpty) {
      FaultBanner.instance.show(banner);
    }
    services.session.leaveLan(route: route);
  }

  /// Test-only reset between cases.
  static void debugReset() {
    _instance?.room.dispose();
    _instance?.assets.dispose();
    _instance = null;
  }
}
