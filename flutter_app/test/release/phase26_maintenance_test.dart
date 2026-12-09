import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:splatik/core/build_info.dart';
import 'package:splatik/data/game_content.dart';
import 'package:splatik/game/engine/engine.dart';

void main() {
  test('Phase 26 maintenance docs and scripts exist', () {
    final required = <String>[
      'docs/PHASE26_MAINTENANCE.md',
      'docs/BUG_TRIAGE.md',
      'docs/EXPERIMENTAL.md',
      'docs/ROLLBACK.md',
      'docs/MAINTENANCE_VALIDATION.md',
      'docs/CHANGELOG.md',
      'scripts/maintenance_gate.ps1',
      'scripts/archive_release.ps1',
    ];
    for (final path in required) {
      expect(File(path).existsSync(), isTrue, reason: path);
    }
  });

  test('stable maintenance identity remains frozen 1.0.0 release', () {
    expect(kAppVersionName, '1.0.0');
    expect(kAppBuildNumber, greaterThanOrEqualTo(26));
    expect(kAppChannel, 'release');
  });

  test('gameplay catalogs unchanged under maintenance', () {
    expect(characters.length, 4);
    expect(maps.length, 10);
    expect(modes.length, 4);
    expect(Difficulty.values.length, 4);
    expect(KO_HEAL, 0.5);
  });

  test('changelog tracks versioned releases', () {
    final text = File('docs/CHANGELOG.md').readAsStringSync();
    expect(text, contains('## [Unreleased]'));
    expect(text, contains('1.0.0'));
    expect(text, contains('build 26'));
  });
}
