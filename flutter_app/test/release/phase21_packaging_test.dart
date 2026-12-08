import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:splatik/assets/asset_paths.dart';
import 'package:splatik/core/build_info.dart';

void main() {
  test('packaging build identity', () {
    expect(kAppVersionName, '1.0.0');
    expect(kAppBuildNumber, greaterThanOrEqualTo(21));
    expect(kAppChannel, 'release');
    expect(kAppName, 'SPLATIK');
  });

  test('local asset catalog non-empty for bundled release', () {
    expect(AssetPaths.allImages.length, greaterThanOrEqualTo(30));
  });

  test('Inno Setup script and packaging scripts exist', () {
    final iss = File('installer/windows/splatik.iss');
    final pkg = File('scripts/package_professional.ps1');
    final validate = File('scripts/validate_release_packages.ps1');
    expect(iss.existsSync(), isTrue);
    expect(pkg.existsSync(), isTrue);
    expect(validate.existsSync(), isTrue);
    final issText = iss.readAsStringSync();
    expect(issText, contains('SPLATIK'));
    expect(issText, contains('Uninstall'));
    expect(issText, contains('desktopicon'));
  });
}
