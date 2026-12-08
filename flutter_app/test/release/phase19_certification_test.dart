import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:splatik/core/build_info.dart';
import 'package:splatik/core/routing/routes.dart';
import 'package:splatik/data/game_content.dart';
import 'package:splatik/game/engine/engine.dart';
import 'package:splatik/services/audio_service.dart';
import 'package:splatik/data/settings_store.dart';

/// Phase 19 certification gates that can run without devices.
/// Does **not** claim READY — documents release invariants + known blockers.
void main() {
  test('release build identity still versioned', () {
    expect(kAppVersionName, isNotEmpty);
    expect(kAppBuildNumber, greaterThan(0));
    expect(kAppChannel, anyOf('rc', 'release', 'beta'));
  });

  test('release omits debug-only route constants still defined for debug', () {
    // Routes exist for debug builds; router gates with !kReleaseMode.
    expect(SplatikRoutes.designGallery, '/design');
    expect(SplatikRoutes.system, isNotEmpty);
    // This test file runs in debug/profile test mode, not as a store APK.
    expect(kReleaseMode, isFalse);
  });

  test('content catalogs complete for production checklist', () {
    expect(characters.length, 4);
    expect(maps.length, 10);
    expect(modes.length, 4);
    expect(Difficulty.values.length, 3);
  });

  test('unlimited paint and KO heal constants hold', () {
    expect(KO_HEAL, 0.5);
    final g = createGame(
      const CreateGameOptions(
        charId: CharId.mango,
        mapId: MapId.seasideMarket,
        mode: ModeId.tagRush,
        difficulty: Difficulty.standard,
        nickname: 'Cert',
        lite: true,
      ),
    );
    final me = myFighter(g);
    final paint0 = me.paint;
    for (var i = 0; i < 30; i++) {
      step(
        g,
        1 / 60,
        const Input(
          moveX: 0,
          moveY: 0,
          aim: 0,
          firing: true,
          roll: false,
          lob: false,
          refill: false,
        ),
      );
    }
    expect(me.paint, paint0);
  });

  test('audio stub still honors mute (no throw)', () {
    final store = SettingsStore();
    final audio = AudioService(store);
    store.update((s) => s.copyWith(muted: true));
    audio.click();
    audio.shoot();
    audio.startMusic();
    expect(audio.isMusicPlaying, isFalse);
  });

  test('documented production blockers remain explicit', () {
    // Mirror CERTIFICATION.md — flip to true only when evidence closes each gap.
    const blockers = <String, bool>{
      'audioParityComplete': false,
      'humanBetaComplete': false,
      'deviceMatrixComplete': false,
      'physicalLanComplete': false,
      'visualGoldensComplete': false,
    };
    expect(
      blockers.values.every((ok) => ok),
      isFalse,
      reason: 'Production READY is forbidden while mandatory gaps remain',
    );
    for (final entry in blockers.entries) {
      expect(
        entry.value,
        isFalse,
        reason: '${entry.key} still open — see docs/CERTIFICATION.md',
      );
    }
  });
}
