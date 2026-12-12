import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// ADR 0006: domain/ is plain Dart, testable without Flutter, drift or Riverpod.
void main() {
  test('domain/ imports only plain dart: libraries and other domain files', () {
    final files = Directory('lib/domain')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();
    expect(files, isNotEmpty);
    for (final file in files) {
      for (final line in file.readAsLinesSync()) {
        if (line.startsWith('import ') || line.startsWith('export ')) {
          // dart:ui is Flutter's engine, so it doesn't count as plain Dart.
          expect(
            line,
            isNot(matches(r"package:|\.\./|dart:ui")),
            reason: file.path,
          );
        }
      }
    }
  });
}
