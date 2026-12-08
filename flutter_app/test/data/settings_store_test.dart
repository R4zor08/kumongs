import 'package:flutter_test/flutter_test.dart';
import 'package:splatik/data/ids.dart';
import 'package:splatik/data/settings_store.dart';

void main() {
  test('settings store updates notify subscribers', () {
    final store = SettingsStore();
    var ticks = 0;
    final cancel = store.subscribe(() => ticks += 1);

    store.update(
      (s) => s.copyWith(nickname: 'SplatKing', favoriteChar: CharId.tiki),
    );
    expect(store.settings.nickname, 'SplatKing');
    expect(store.settings.favoriteChar, CharId.tiki);
    expect(ticks, 1);

    store.reset();
    expect(store.settings.nickname, 'IslandAce');
    expect(ticks, 2);

    cancel();
    store.update((s) => s.copyWith(muted: true));
    expect(ticks, 2);
  });
}
