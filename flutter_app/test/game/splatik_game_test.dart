import 'package:flutter_test/flutter_test.dart';
import 'package:splatik/core/constants.dart';
import 'package:splatik/data/ids.dart';
import 'package:splatik/game/engine/engine.dart';
import 'package:splatik/game/splatik_game.dart';
import 'package:splatik/game/sprites/sprites.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('SplatikGame boots match sim with seaside market', () async {
    final game = SplatikGame(
      charId: CharId.mango,
      mapId: MapId.seasideMarket,
      mode: ModeId.tagRush,
      difficulty: Difficulty.standard,
      nickname: 'Tester',
    );
    expect(arenaWidth, 1600);
    expect(arenaHeight, 1000);

    await game.onLoad();
    expect(game.game.phase, Phase.countdown);
    expect(game.game.fighters, hasLength(4));
    expect(myFighter(game.game).id, CharId.mango);

    await game.restart();
    expect(game.game.phase, Phase.countdown);
    expect(game.matchPaused, isFalse);
    expect(game.renderer.isReady, isTrue);
    expect(peekSpriteAtlas(CharId.mango), isNotNull);

    game.onRemove();
  });
}
