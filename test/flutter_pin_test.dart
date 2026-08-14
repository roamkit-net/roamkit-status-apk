import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final pin = File('.flutter-version').readAsStringSync().trim();
  final ci = File('.github/workflows/ci-flutter.yml').readAsStringSync();
  final release = File('.github/workflows/release-apk.yml').readAsStringSync();
  final settings = File('android/settings.gradle.kts').readAsStringSync();
  final wrapper =
      File('android/gradle/wrapper/gradle-wrapper.properties').readAsStringSync();
  final app = File('android/app/build.gradle.kts').readAsStringSync();

  test('Flutter pin is the only SDK version workflows install', () {
    expect(pin, '3.32.7');
    expect(ci, contains('.flutter-version'));
    expect(release, contains('.flutter-version'));
    expect(ci, contains('assemble-debug'));
    expect(ci, contains('flutter build apk --debug'));
    expect(ci, contains('steps.flutter.outputs.version'));
    expect(release, contains('steps.flutter.outputs.version'));
    expect(ci, isNot(contains('flutter-version: "3.')));
    expect(release, isNot(contains('flutter-version: "3.')));
    expect(ci, isNot(contains('3.47')));
    expect(release, isNot(contains('3.47')));
  });

  test('Android Gradle stays on the 3.32.7-compatible set', () {
    expect(settings, contains('com.android.application") version "8.7.3"'));
    expect(settings, contains('org.jetbrains.kotlin.android") version "2.1.0"'));
    expect(settings, isNot(contains('9.1.0')));
    expect(settings, isNot(contains('2.4.0')));
    expect(wrapper, contains('gradle-8.12'));
    expect(wrapper, isNot(contains('gradle-9.')));
    expect(app, contains('compileSdk = 36'));
    expect(app, contains('ndkVersion = "27.0.12077973"'));
    expect(app, contains('minSdk = maxOf(flutter.minSdkVersion, 23)'));
    expect(app, contains('ROAMKIT_REQUIRE_RELEASE_SIGNING'));
    expect(app, isNot(contains('System.getenv("CI")')));
  });
}
