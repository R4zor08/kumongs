import 'package:flutter_test/flutter_test.dart';
import 'package:splatik/data/game_content.dart';

void main() {
  group('ported game content parity', () {
    test('characters match original roster', () {
      expect(characters, hasLength(4));
      expect(characters.map((c) => c.id), [
        CharId.mango,
        CharId.tiki,
        CharId.miso,
        CharId.ube,
      ]);
      expect(charById(CharId.mango).name, 'MANGO');
      expect(charById(CharId.ube).stats.health, 125);
      expect(charById(CharId.miso).stats.fireRate, closeTo(0.18, 0.0001));
    });

    test('maps match original count and wire ids', () {
      expect(maps, hasLength(10));
      expect(mapById(MapId.seasideMarket).name, 'Seaside Market');
      expect(mapById(MapId.seasideMarket).obstacles, isNotEmpty);
      expect(mapById(MapId.waterPark).id.wire, 'water-park');
      expect(maps.map((m) => m.id.wire).toSet(), {
        'seaside-market',
        'barangay-plaza',
        'bamboo-forest',
        'volcanic-island',
        'midnight-fiesta',
        'pirate-harbor',
        'crystal-cavern',
        'rice-terrace',
        'coconut-beach',
        'water-park',
      });
    });

    test('modes and difficulties match original', () {
      expect(modes, hasLength(4));
      expect(modeById(ModeId.tagRush).target, 7);
      expect(modeById(ModeId.duoDash).target, 12);
      expect(difficulties, hasLength(3));
      expect(tips, hasLength(6));
    });

    test('default settings match original defaults', () {
      expect(defaultSettings.nickname, 'IslandAce');
      expect(defaultSettings.favoriteChar, CharId.mango);
      expect(defaultSettings.master, closeTo(0.8, 0.0001));
      expect(defaultSettings.shapeMarkers, isTrue);
    });
  });
}
