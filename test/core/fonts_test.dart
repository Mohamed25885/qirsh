import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final pubspec = File('pubspec.yaml').readAsStringSync();

  test('both Plex families are bundled, so no font is fetched at runtime', () {
    for (final family in ['IBM Plex Sans', 'IBM Plex Sans Arabic']) {
      expect(pubspec, contains('- family: $family\n'));
    }
    final assets = RegExp(r'asset: (assets/fonts/\S+\.ttf)')
        .allMatches(pubspec)
        .map((m) => m[1]!)
        .toList();
    // Light (the hero figure) up to Bold, for both families.
    expect(assets, hasLength(10));
    for (final path in assets) {
      expect(File(path).existsSync(), isTrue, reason: path);
    }
    expect(File('assets/fonts/OFL.txt').existsSync(), isTrue);
    expect(pubspec, isNot(contains('google_fonts')));
  });
}
