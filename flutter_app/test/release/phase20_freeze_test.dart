import 'package:flutter_test/flutter_test.dart';
import 'package:splatik/core/build_info.dart';
import 'package:splatik/data/game_content.dart';
import 'package:splatik/game/engine/engine.dart';
import 'package:splatik/services/audio_service.dart';
import 'package:splatik/data/settings_store.dart';

void main() {
  test('v1.0.0 release freeze identity', () {
    expect(kAppVersionName, '1.0.0');
    expect(kAppBuildNumber, greaterThanOrEqualTo(20));
    expect(kAppChannel, 'release');
    expect(kAppBuildLabel, startsWith('SPLATIK 1.0.0'));
  });

  test('frozen content catalogs unchanged', () {
    expect(characters.length, 4);
    expect(maps.length, 10);
    expect(modes.length, 4);
    expect(Difficulty.values.length, 3);
    expect(KO_HEAL, 0.5);
  });

  test('audio stub mute gates remain after log cleanup', () {
    final store = SettingsStore();
    final audio = AudioService(store);
    store.update((s) => s.copyWith(muted: true));
    audio.click();
    audio.shoot();
    audio.startMusic();
    expect(audio.isMusicPlaying, isFalse);
  });
}
