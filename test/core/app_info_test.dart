import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/core/app_info.dart';

void main() {
  test('the About version equals the pubspec version', () {
    final line = File('pubspec.yaml')
        .readAsLinesSync()
        .firstWhere((l) => l.startsWith('version:'));
    expect(line.split(RegExp(r'[: +]+'))[1], appVersion);
  });
}
