import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Locked brand-art paths copied 1:1 from the sibling consumer launcher tree.
/// Widget vectors and managed-config XML are intentionally absent.
const expectedBrandHashes = <String, String>{
  'android/app/src/main/res/mipmap-mdpi/ic_launcher.png':
      '79705e21b8d45a4f4ac9a1f4bb94804e5f79b3ad874eac6fde2688058930250f',
  'android/app/src/main/res/mipmap-mdpi/ic_launcher_background.png':
      'd9d7452390a2ff8195bc322efc4a1c20bd98bb2cdf597727cac8990d5b2cbc94',
  'android/app/src/main/res/mipmap-mdpi/ic_launcher_foreground.png':
      'a4b01f958a2f2b2504e1811bb270f64400c7ad68a6441216ae73ff4ae850ec75',
  'android/app/src/main/res/mipmap-mdpi/ic_launcher_monochrome.png':
      '5049c972f78eb5178f5fa522ee4e2b8c68ebc203dc2fd183fd494cdea2de07b8',
  'android/app/src/main/res/mipmap-hdpi/ic_launcher.png':
      '36218a0e149ba51fbcf6dc7205c5961cee3f6c90a0fe5a3446e878a9e6bb3bbe',
  'android/app/src/main/res/mipmap-hdpi/ic_launcher_background.png':
      '6096df7e591089cc4e912bd6b58afaa3817e93c31010a96594f8236b36df1b1f',
  'android/app/src/main/res/mipmap-hdpi/ic_launcher_foreground.png':
      '27e9c1fea3dea73fc7c3962479262939010950a0085c1262f2d04ff40a4bbc3e',
  'android/app/src/main/res/mipmap-hdpi/ic_launcher_monochrome.png':
      '1292b64847d293b7159af04590a06573966e7eb453ae196102871535632f0ce5',
  'android/app/src/main/res/mipmap-xhdpi/ic_launcher.png':
      'd7564c2e3c47e05b572b57d76dd4f17180169904f6b4bdf4bd66c6f400aec6a3',
  'android/app/src/main/res/mipmap-xhdpi/ic_launcher_background.png':
      'bdff1c4a77611f4b7de8d9ddd441bade5a821f278e50ad3eec24a4a93a751dbe',
  'android/app/src/main/res/mipmap-xhdpi/ic_launcher_foreground.png':
      '687a31dd4ee728b873988742366d5a33e0fd9b8431262cc69941b376ec321979',
  'android/app/src/main/res/mipmap-xhdpi/ic_launcher_monochrome.png':
      '652dd05316b2f8a1faf34d62956d719f7ba918c4be60f1e4c7a0d75dc223896b',
  'android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png':
      'cdb85188b304e59231acfb7367026768376938b480690be81a3e41d386dc512a',
  'android/app/src/main/res/mipmap-xxhdpi/ic_launcher_background.png':
      '4f9104545084c0e2a5cf8f799a16bccc49e3199af5369b10cc712e463103cd68',
  'android/app/src/main/res/mipmap-xxhdpi/ic_launcher_foreground.png':
      '7e3a8ceca225a5696db57301d1e454359b89db37371644839b0cfcca468560a8',
  'android/app/src/main/res/mipmap-xxhdpi/ic_launcher_monochrome.png':
      '62af072537dd1c34b47897e8028c18cf60d21bf2730bb506b85a1fb231bb2684',
  'android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png':
      '48bddfa23916ae507bebe424143f5745bb9cd39b73d972d9d339d8cc93d5e1fc',
  'android/app/src/main/res/mipmap-xxxhdpi/ic_launcher_background.png':
      'b6ef0a7b099a01ec82e11546a518949d13e65aae39a6e92a98b597388d2112cd',
  'android/app/src/main/res/mipmap-xxxhdpi/ic_launcher_foreground.png':
      '7f5ac1111ae60774aae236e4343b5c27568d616379daf75b0962a4724b413bf2',
  'android/app/src/main/res/mipmap-xxxhdpi/ic_launcher_monochrome.png':
      '2fb5f226810a34c06ed6c250f218932871b962ee23f7edb439ce3322c5d53245',
  'android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml':
      '4bab3c59768636d72264d7db9321872f9325713beb66797b7dbfe41c11d90320',
  'android/app/src/main/res/drawable/splash_logo.png':
      '1d39106346fd5b2ef1b1c28f378b532bb4027a774347d1600b013ae1f2d51f5e',
  'android/app/src/main/res/drawable/launch_background.xml':
      'ba683b783e143be40462482029e4a931a9631be1ee20bebc19718cefd3eb5d68',
  'android/app/src/main/res/drawable-v21/launch_background.xml':
      'ba683b783e143be40462482029e4a931a9631be1ee20bebc19718cefd3eb5d68',
  'assets/branding/ic_launcher_1024.png':
      'bd1bdc8e329461fca85050604b6c50d89caacc10f0b89b67af2d790c54e86ae5',
  'assets/branding/ic_launcher_foreground.png':
      'bd1bdc8e329461fca85050604b6c50d89caacc10f0b89b67af2d790c54e86ae5',
  'assets/branding/ic_launcher_source.png':
      '54cc3638ccac4bb1e6a33b0947b6cf798e914e3058ad1fa45b9d61f6d72c8e42',
  'assets/branding/roamkit.png':
      '54cc3638ccac4bb1e6a33b0947b6cf798e914e3058ad1fa45b9d61f6d72c8e42',
};

String _sha256(File file) {
  final result = Process.runSync('sha256sum', [file.path]);
  expect(result.exitCode, 0, reason: result.stderr.toString());
  return (result.stdout as String).trim().split(RegExp(r'\s+')).first;
}

Directory? _siblingBrandSource(Directory statusRoot) {
  final parent = statusRoot.parent;
  if (!parent.existsSync()) {
    return null;
  }
  for (final entity in parent.listSync()) {
    if (entity is! Directory) {
      continue;
    }
    if (entity.absolute.path == statusRoot.absolute.path) {
      continue;
    }
    final marker = File(
      '${entity.path}/android/app/src/main/res/drawable/splash_logo.png',
    );
    if (marker.existsSync()) {
      return entity;
    }
  }
  return null;
}

void main() {
  test('locked brand art matches SHA-256 and sibling tree when present', () {
    final statusRoot = Directory.current;
    final mismatches = <String>[];

    for (final entry in expectedBrandHashes.entries) {
      final file = File('${statusRoot.path}/${entry.key}');
      if (!file.existsSync()) {
        mismatches.add('missing ${entry.key}');
        continue;
      }
      final digest = _sha256(file);
      if (digest != entry.value) {
        mismatches.add('${entry.key} status=$digest expected=${entry.value}');
      }
    }

    expect(
      File('${statusRoot.path}/android/app/src/main/res/xml/app_restrictions.xml')
          .existsSync(),
      isFalse,
    );
    expect(
      Directory('${statusRoot.path}/android/app/src/main/res/drawable')
          .listSync()
          .whereType<File>()
          .any((file) => file.uri.pathSegments.last.startsWith('widget_ic_')),
      isFalse,
    );

    final sibling = _siblingBrandSource(statusRoot);
    if (sibling != null) {
      for (final entry in expectedBrandHashes.entries) {
        final file = File('${sibling.path}/${entry.key}');
        if (!file.existsSync()) {
          mismatches.add('sibling missing ${entry.key}');
          continue;
        }
        final digest = _sha256(file);
        if (digest != entry.value) {
          mismatches.add(
            '${entry.key} sibling=$digest expected=${entry.value}',
          );
        }
      }
    }

    expect(mismatches, isEmpty, reason: mismatches.join('\n'));
  });
}
