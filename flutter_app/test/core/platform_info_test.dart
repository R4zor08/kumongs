import 'package:flutter_test/flutter_test.dart';
import 'package:splatik/core/platform/platform_info.dart';

void main() {
  test('platform label is non-empty', () {
    expect(PlatformInfo.label, isNotEmpty);
  });
}
