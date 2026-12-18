import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'no AlertDialog or raw SnackBar in lib/ outside lib/core/widgets and the theme',
    () {
      final raw = RegExp(r'AlertDialog|SnackBar|\bshowDialog\(');
      final found = <String>[];
      for (final file in Directory('lib').listSync(recursive: true)) {
        if (file is! File || !file.path.endsWith('.dart')) continue;
        final path = file.path.replaceAll(r'\', '/');
        if (path.startsWith('lib/core/widgets/') ||
            path == 'lib/core/theme.dart') {
          continue;
        }
        if (raw.hasMatch(file.readAsStringSync())) found.add(path);
      }
      expect(found, isEmpty);
    },
  );

  test('every bottom sheet in lib/ opens through showQirshSheet', () {
    final raw = RegExp(
      r'showModalBottomSheet|showMotionSheet\(|showBottomSheet\(|showCupertinoModalPopup\(',
    );
    final found = <String>[];
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      final path = file.path.replaceAll(r'\', '/');
      if (path == 'lib/core/widgets/qirsh_sheet.dart' ||
          path == 'lib/core/motion/motion.dart') {
        continue;
      }
      // A mention in a // comment is not a call.
      final code = file.readAsStringSync().replaceAll(RegExp(r'//.*'), '');
      if (raw.hasMatch(code)) found.add(path);
    }
    expect(found, isEmpty);
  });
}
