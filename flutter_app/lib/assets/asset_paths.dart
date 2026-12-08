import '../data/ids.dart';

/// Bundled asset path catalog. All gameplay/UI images are local — no CDN at runtime.
abstract final class AssetPaths {
  static const String menuBg = 'assets/images/ui/menu_bg.jpg';

  static String characterArt(CharId id) =>
      'assets/images/characters/${id.name}_art.jpg';

  static String mapArt(MapId id) => 'assets/images/maps/${id.wire}_art.jpg';

  static String mapArena(MapId id) =>
      'assets/images/maps/${id.wire}_arena.jpg';

  static String sheetFront(CharId id) =>
      'assets/images/sheets/${id.name}_front.png';

  static String sheetBack(CharId id) =>
      'assets/images/sheets/${id.name}_back.jpg';

  static String sheetExtra(CharId id) =>
      'assets/images/sheets/${id.name}_extra.png';

  /// Every image asset required for offline play / UI.
  static List<String> get allImages {
    final paths = <String>[menuBg];
    for (final id in CharId.values) {
      paths
        ..add(characterArt(id))
        ..add(sheetFront(id))
        ..add(sheetBack(id))
        ..add(sheetExtra(id));
    }
    for (final id in MapId.values) {
      paths
        ..add(mapArt(id))
        ..add(mapArena(id));
    }
    return paths;
  }

  /// Menu / character-select warm set (lighter than full sheet preload).
  static List<String> get menuWarmset {
    final paths = <String>[menuBg];
    for (final id in CharId.values) {
      paths.add(characterArt(id));
    }
    for (final id in MapId.values) {
      paths.add(mapArt(id));
    }
    return paths;
  }

  /// Match warm set: arena floors + sprite sheets for the four fighters.
  static List<String> matchWarmset(MapId mapId) {
    final paths = <String>[mapArena(mapId), mapArt(mapId)];
    for (final id in CharId.values) {
      paths
        ..add(sheetFront(id))
        ..add(sheetBack(id))
        ..add(sheetExtra(id))
        ..add(characterArt(id));
    }
    return paths;
  }
}
