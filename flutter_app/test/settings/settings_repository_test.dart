import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:splatik/data/ids.dart';
import 'package:splatik/data/models.dart';
import 'package:splatik/settings/settings_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('settings repository round-trips values', () async {
    SharedPreferences.setMockInitialValues({});
    final repo = await SettingsRepository.open();
    final store = repo.loadStore();
    expect(store.settings.nickname, 'IslandAce');

    final next = defaultSettings.copyWith(
      nickname: 'SplatKing',
      favoriteChar: CharId.ube,
      muted: true,
    );
    await repo.save(next);

    final repo2 = await SettingsRepository.open();
    final loaded = repo2.loadStore().settings;
    expect(loaded.nickname, 'SplatKing');
    expect(loaded.favoriteChar, CharId.ube);
    expect(loaded.muted, isTrue);
  });
}
