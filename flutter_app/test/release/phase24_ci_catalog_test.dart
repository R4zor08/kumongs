import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:splatik/core/build_info.dart';

void main() {
  test('CI workflow and gate scripts exist', () {
    expect(File('../.github/workflows/ci.yml').existsSync(), isTrue);
    expect(File('scripts/ci_gate.ps1').existsSync(), isTrue);
    expect(File('scripts/secret_scan.ps1').existsSync(), isTrue);
    expect(File('scripts/secret_scan.sh').existsSync(), isTrue);
    expect(File('docs/PHASE24_CI.md').existsSync(), isTrue);
  });

  test('automated suites cover gameplay, LAN, perf, fault', () {
    final required = <String>[
      'test/game/terrain_collision_test.dart',
      'test/game/engine_parity_test.dart',
      'test/game/modes_bots_cup_test.dart',
      'test/game/perf_phase13_test.dart',
      'test/game/phase15_stability_test.dart',
      'test/networking/lan_protocol_test.dart',
      'test/networking/lan_reliability_test.dart',
      'test/core/phase23_fault_test.dart',
      'integration_test/app_boot_smoke_test.dart',
    ];
    for (final path in required) {
      expect(File(path).existsSync(), isTrue, reason: path);
    }
  });

  test('release channel build identity remains versioned', () {
    expect(kAppVersionName, '1.0.0');
    expect(kAppBuildNumber, greaterThanOrEqualTo(22));
    expect(kAppChannel, 'release');
  });

  test('signing example has placeholders only; key.properties not tracked', () {
    final example = File('android/key.properties.example').readAsStringSync();
    expect(example, contains('YOUR_STORE_PASSWORD'));
    expect(example, contains('YOUR_KEY_PASSWORD'));
    final tracked = Process.runSync('git', [
      'ls-files',
      '--error-unmatch',
      'android/key.properties',
    ]);
    expect(
      tracked.exitCode,
      isNot(0),
      reason: 'key.properties must not be git-tracked',
    );
  });
}
