import 'dart:async';

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';

import '../core/logging/app_logger.dart';
import '../data/ids.dart';
import 'asset_paths.dart';

/// Preloads and caches decoded images so gameplay / menus avoid repeat decode.
class AssetManager {
  AssetManager();

  final Map<String, ImageInfo> _cache = {};
  final Set<String> _missing = {};
  bool _initialized = false;

  bool get isReady => _initialized;
  Set<String> get missing => Set.unmodifiable(_missing);
  int get cachedCount => _cache.length;

  ImageInfo? operator [](String assetPath) => _cache[assetPath];

  /// Verify every catalogued image exists in the asset bundle (no decode).
  Future<List<String>> verifyBundlePresence() async {
    final missing = <String>[];
    for (final path in AssetPaths.allImages) {
      try {
        await rootBundle.load(path);
      } catch (_) {
        missing.add(path);
        _missing.add(path);
      }
    }
    return missing;
  }

  Future<ImageInfo> load(String assetPath, {double pixelRatio = 1}) async {
    final hit = _cache[assetPath];
    if (hit != null) {
      return hit;
    }
    final provider = AssetImage(assetPath);
    final stream = provider.resolve(
      ImageConfiguration(devicePixelRatio: pixelRatio),
    );
    final completer = Completer<ImageInfo>();
    late ImageStreamListener listener;
    listener = ImageStreamListener(
      (info, _) {
        stream.removeListener(listener);
        _cache[assetPath] = info;
        if (!completer.isCompleted) {
          completer.complete(info);
        }
      },
      onError: (error, stack) {
        stream.removeListener(listener);
        _missing.add(assetPath);
        appLog.e('Asset decode failed: $assetPath', error, stack);
        if (!completer.isCompleted) {
          completer.completeError(error, stack);
        }
      },
    );
    stream.addListener(listener);
    return completer.future;
  }

  Future<void> preload(
    Iterable<String> paths, {
    double pixelRatio = 1,
    void Function(int done, int total)? onProgress,
  }) async {
    final list = paths.toList(growable: false);
    var done = 0;
    for (final path in list) {
      try {
        await load(path, pixelRatio: pixelRatio);
      } catch (_) {
        // Recorded in _missing; continue so one bad asset doesn't halt boot.
      }
      done++;
      onProgress?.call(done, list.length);
    }
  }

  Future<void> preloadMenu({double pixelRatio = 1}) =>
      preload(AssetPaths.menuWarmset, pixelRatio: pixelRatio);

  /// Arena floor + character sheets for [mapId] (non-blocking warm from gameplay).
  Future<void> preloadMatch(MapId mapId, {double pixelRatio = 1}) =>
      preload(AssetPaths.matchWarmset(mapId), pixelRatio: pixelRatio);

  Future<void> preloadAllImages({double pixelRatio = 1}) async {
    await preload(AssetPaths.allImages, pixelRatio: pixelRatio);
    _initialized = true;
    appLog.i(
      'AssetManager ready cached=$cachedCount missing=${_missing.length}',
    );
  }

  void dispose() {
    for (final info in _cache.values) {
      info.dispose();
    }
    _cache.clear();
  }
}
