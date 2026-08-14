import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Repository-wide search required by ADR 022.
///
/// This file is the only place those needles may appear.
void main() {
  test('repository has no managed-device leftovers', () {
    final root = Directory.current;
    final needles = <String>[
      'UEM',
      'bbuem',
      'device_serial',
      'device_external_id',
      'credential',
      '/device/',
      'RestrictionsManager',
    ];
    final skipNames = <String>{
      'standalone_strip_test.dart',
      'pubspec.lock',
    };
    final hits = <String>[];

    for (final entity in root.listSync(recursive: true)) {
      if (entity is! File) {
        continue;
      }
      final path = entity.path;
      if (path.contains('${Platform.pathSeparator}.dart_tool') ||
          path.contains('${Platform.pathSeparator}.git') ||
          path.contains('${Platform.pathSeparator}build${Platform.pathSeparator}') ||
          path.contains('${Platform.pathSeparator}.idea') ||
          skipNames.contains(entity.uri.pathSegments.last)) {
        continue;
      }
      final lower = path.toLowerCase();
      if (lower.endsWith('.png') ||
          lower.endsWith('.jar') ||
          lower.endsWith('.so') ||
          lower.endsWith('.iml')) {
        continue;
      }
      String text;
      try {
        text = entity.readAsStringSync();
      } on FileSystemException {
        continue;
      }
      for (final needle in needles) {
        if (text.contains(needle)) {
          hits.add('$path: $needle');
        }
      }
    }

    expect(hits, isEmpty, reason: hits.join('\n'));
  });
}
