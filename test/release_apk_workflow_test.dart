import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('main publishes a signed production APK', () {
    final yaml = File('.github/workflows/release-apk.yml').readAsStringSync();
    expect(yaml, contains('branches: [main]'));
    expect(yaml, contains('ROAMKIT_REQUIRE_RELEASE_SIGNING'));
    expect(yaml, contains('https://api.roamkit.net'));
    expect(yaml, contains('roamkit-status.apk'));
    expect(yaml, contains('action-gh-release'));
    expect(yaml, isNot(contains('ROAMKIT_STATUS_MOCK')));
    expect(yaml, isNot(contains('api.staging')));
    expect(yaml, contains('.flutter-version'));
  });
}
