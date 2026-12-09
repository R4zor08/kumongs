import 'package:flutter_test/flutter_test.dart';
import 'package:splatik/assets/asset_paths.dart';
import 'package:splatik/core/routing/routes.dart';
import 'package:splatik/data/game_content.dart';

/// Static parity guards for Phase 10 release checklist.
void main() {
  test('11 original screens remain routed', () {
    expect(SplatikRoutes.frameIds.length, 11);
    expect(SplatikRoutes.mainMenu, '/');
    expect(SplatikRoutes.gameplay, '/game');
    expect(SplatikRoutes.settings, '/settings');
  });

  test('4 characters, 10 maps, 4 modes, 4 difficulties', () {
    expect(CharId.values, hasLength(4));
    expect(MapId.values, hasLength(10));
    expect(ModeId.values, hasLength(4));
    expect(Difficulty.values, hasLength(4));
    expect(characters, hasLength(4));
    expect(maps, hasLength(10));
    expect(modes, hasLength(4));
  });

  test('all gameplay images are catalogued locally', () {
    expect(AssetPaths.allImages, hasLength(37));
    for (final path in AssetPaths.allImages) {
      expect(path.startsWith('assets/'), isTrue);
      expect(path.contains('http'), isFalse);
    }
  });

  test('Phase 12 content ids cover every character map mode difficulty', () {
    for (final id in CharId.values) {
      expect(charById(id).id, id);
    }
    for (final id in MapId.values) {
      expect(mapById(id).id, id);
      expect(mapById(id).frame.main, isNot(equals(mapById(id).frame.trim)));
    }
    for (final id in ModeId.values) {
      expect(modeById(id).id, id);
    }
    expect(
      Difficulty.values.map((d) => d.name).toSet(),
      containsAll(['easy', 'normal', 'hard', 'insane']),
    );
  });
}
