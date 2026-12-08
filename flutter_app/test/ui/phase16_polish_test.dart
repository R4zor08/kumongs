import 'package:flutter_test/flutter_test.dart';
import 'package:splatik/data/game_content.dart';
import 'package:splatik/data/settings_store.dart';
import 'package:splatik/game/engine/engine.dart';
import 'package:splatik/game/splatik_game.dart';
import 'package:splatik/services/audio_service.dart';
import 'package:splatik/ui/hearts.dart';

void main() {
  test('heart slots match web (25 HP per heart, Ube = 5)', () {
    expect(heartSlotsFor(100), 4);
    expect(heartSlotsFor(125), 5);
    expect(heartSlotEmpty(50, 0), isFalse);
    expect(heartSlotEmpty(50, 2), isTrue);
    expect(filledHearts(50, 100), 2);
    expect(filledHearts(125, 125), 5);
  });

  test('MatchHudSnapshot exposes fighter alive/eliminated and mode target', () {
    final g = createGame(
      const CreateGameOptions(
        charId: CharId.ube,
        mapId: MapId.seasideMarket,
        mode: ModeId.tagRush,
        difficulty: Difficulty.standard,
        nickname: 'P',
      ),
    );
    final snap = MatchHudSnapshot.from(g, fps: 60);
    expect(snap.playerMaxHp, 125);
    expect(snap.modeTarget, modeById(ModeId.tagRush).target);
    expect(snap.aliveByChar.length, g.fighters.length);
    expect(snap.eliminatedByChar.length, g.fighters.length);
    expect(MatchHudSnapshot.from(g, fps: 60.4).visuallyEquals(snap), isTrue);
  });

  test('AudioService music start is idempotent; stop clears flag', () {
    final store = SettingsStore();
    final audio = AudioService(store);
    audio.startMusic();
    expect(audio.isMusicPlaying, isTrue);
    audio.startMusic();
    expect(audio.isMusicPlaying, isTrue);
    audio.stopMusic();
    expect(audio.isMusicPlaying, isFalse);
  });

  test('haptics setting defaults on and copyWith works', () {
    expect(defaultSettings.haptics, isTrue);
    expect(defaultSettings.copyWith(haptics: false).haptics, isFalse);
  });
}
