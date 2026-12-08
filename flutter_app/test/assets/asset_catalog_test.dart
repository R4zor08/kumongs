import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:splatik/assets/asset_paths.dart';
import 'package:splatik/data/ids.dart';
import 'package:splatik/data/sheets.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('catalog lists 37 unique image assets', () {
    final paths = AssetPaths.allImages;
    expect(paths.length, 37);
    expect(paths.toSet().length, 37);
    expect(paths, contains(AssetPaths.menuBg));
  });

  test('every catalogued image exists in the asset bundle', () async {
    final missing = <String>[];
    for (final path in AssetPaths.allImages) {
      try {
        final data = await rootBundle.load(path);
        expect(data.lengthInBytes, greaterThan(500), reason: path);
      } catch (e) {
        missing.add('$path ($e)');
      }
    }
    expect(missing, isEmpty, reason: missing.join('\n'));
  });

  test('fonts are registered as bundle bytes', () async {
    for (final path in [
      'assets/fonts/LilitaOne-Regular.ttf',
      'assets/fonts/Nunito-Bold.ttf',
      'assets/fonts/Nunito-ExtraBold.ttf',
      'assets/fonts/Nunito-Black.ttf',
    ]) {
      final data = await rootBundle.load(path);
      expect(data.lengthInBytes, greaterThan(10000), reason: path);
    }
  });

  test('sheet frame data matches original anim coverage', () {
    for (final id in CharId.values) {
      final sheet = sheetsFor(id);
      expect(sheet.sources.length, 3);
      expect(sheet.anims.keys, containsAll(AnimName.values));
      expect(sheet.back.idle.length, greaterThanOrEqualTo(4));
      expect(sheet.back.run.length, greaterThanOrEqualTo(6));
      for (final frames in sheet.anims.values) {
        expect(frames, isNotEmpty);
        for (final f in frames) {
          expect(f.source, inInclusiveRange(0, 2));
          expect(f.w, greaterThan(0));
          expect(f.h, greaterThan(0));
        }
      }
    }
  });

  test('mango idle frame 0 matches sheets.ts coordinates', () {
    final f = sheetsFor(CharId.mango).anims[AnimName.idle]!.first;
    expect(f.source, 0);
    expect(f.x, 25);
    expect(f.y, 13);
    expect(f.w, 130);
    expect(f.h, 132);
    expect(f.anchorX, 62);
    expect(f.anchorY, 127);
  });
}
