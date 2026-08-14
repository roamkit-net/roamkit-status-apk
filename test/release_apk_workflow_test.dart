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
  });

  test('Android Gradle matches Flutter 3.32.7 CI', () {
    final settings = File('android/settings.gradle.kts').readAsStringSync();
    final wrapper =
        File('android/gradle/wrapper/gradle-wrapper.properties').readAsStringSync();
    expect(settings, contains('8.7.3'));
    expect(settings, isNot(contains('9.1.0')));
    expect(wrapper, contains('gradle-8.12'));
  });
}
