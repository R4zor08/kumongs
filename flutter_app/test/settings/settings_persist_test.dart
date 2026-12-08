import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:splatik/data/ids.dart';
import 'package:splatik/services/app_services.dart';
import 'package:splatik/settings/settings_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('audio prefs persist across AppServices restarts', () async {
    SharedPreferences.setMockInitialValues({});
    AppServices.debugReset();
    final first = await AppServices.initialize(
      force: true,
      preloadAssets: false,
    );
    first.settingsStore.update(
      (s) => s.copyWith(
        muted: true,
        master: 0.4,
        music: 0.2,
        sfx: 0.6,
        nickname: 'ReefRider',
        favoriteChar: CharId.tiki,
      ),
    );
    // Allow subscribe save microtask.
    await Future<void>.delayed(Duration.zero);
    await first.settingsRepository.save(first.settingsStore.settings);

    AppServices.debugReset();
    final second = await AppServices.initialize(
      force: true,
      preloadAssets: false,
    );
    final s = second.settingsStore.settings;
    expect(s.muted, isTrue);
    expect(s.master, closeTo(0.4, 0.001));
    expect(s.music, closeTo(0.2, 0.001));
    expect(s.sfx, closeTo(0.6, 0.001));
    expect(s.nickname, 'ReefRider');
    expect(s.favoriteChar, CharId.tiki);

    // Direct repo round-trip also holds.
    final repo = await SettingsRepository.open();
    final again = repo.loadStore().settings;
    expect(again.nickname, 'ReefRider');
    expect(again.muted, isTrue);
  });
}
