import 'package:flutter_test/flutter_test.dart';
import 'package:splatik/core/platform/display_config.dart';
import 'package:splatik/data/game_content.dart';
import 'package:splatik/data/settings_store.dart';
import 'package:splatik/game/engine/engine.dart';
import 'package:splatik/game/perf/perf.dart';
import 'package:splatik/networking/netsync.dart';
import 'package:splatik/services/audio_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('AutoGraphics forceDown steps toward battery', () {
    final c = AutoGraphicsController(enabled: true)
      ..reset(GraphicsQuality.high);
    expect(c.forceDown().rank, GraphicsQuality.balanced.rank);
    expect(c.forceDown().rank, GraphicsQuality.battery.rank);
    expect(c.forceDown().rank, GraphicsQuality.battery.rank);
  });

  test('GuestSync noteActivity resets silence clock', () async {
    final g = createGame(
      const CreateGameOptions(
        charId: CharId.mango,
        mapId: MapId.seasideMarket,
        mode: ModeId.tagRush,
        difficulty: Difficulty.chill,
        nickname: 'G',
        lite: true,
      ),
    );
    final guest = GuestSync(g);
    // Seed as if a snap was applied.
    guest.started = true;
    guest.noteActivity();
    final a = guest.silence();
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(guest.silence(), greaterThanOrEqualTo(a));
    guest.noteActivity();
    expect(guest.silence(), lessThan(0.05));
  });

  test('AudioService pause/resume is idempotent', () {
    final audio = AudioService(SettingsStore());
    audio.pauseAll();
    expect(audio.isPaused, isTrue);
    audio.pauseAll();
    expect(audio.isPaused, isTrue);
    audio.resumeAll();
    expect(audio.isPaused, isFalse);
  });

  test('reapplyImmersiveDisplay is safe off Android', () async {
    // On Windows/test VM this is a no-op and must not throw.
    await reapplyImmersiveDisplay();
  });

  test('FixedTimestep reset after suspend-style hitch clamps catch-up', () {
    final clock = FixedTimestep(maxSteps: 5);
    var steps = 0;
    for (var i = 0; i < 60; i++) {
      clock.advance(1 / 60, (_) => steps++);
    }
    clock.reset();
    var hitch = 0;
    clock.advance(2.0, (_) => hitch++);
    expect(hitch, lessThanOrEqualTo(5));
  });
}
