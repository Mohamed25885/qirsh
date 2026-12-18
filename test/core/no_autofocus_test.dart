import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('no input in lib/ sets autofocus: true (docs/design/theme.md)', () {
    final found = <String>[];
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      final code = file.readAsStringSync().replaceAll(RegExp(r'//.*'), '');
      if (RegExp(r'autofocus:\s*true').hasMatch(code)) {
        found.add(file.path.replaceAll(r'\', '/'));
      }
    }
    expect(found, isEmpty);
  });
}
