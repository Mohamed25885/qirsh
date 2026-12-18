// Onboarding's sizes against the canvas, with the real fonts (the test font
// is as wide as it is tall and would wrap everything).
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/widgets/coin_mark.dart';
import 'package:qirsh/core/widgets/qirsh_mark.dart';
import 'package:qirsh/core/widgets/rows.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

Future<void> _loadFonts() async {
  final manifest =
      jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final family in manifest.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(family['family'] as String);
    for (final font in (family['fonts'] as List).cast<Map>()) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
}

Future<void> _pump(WidgetTester tester, String language, Size size) async {
  final c = makeContainer();
  await pumpQirsh(tester, c, phoneStorage: {'locale': language});
  await tester.runAsync(_loadFonts);
  tester.view.physicalSize = size;
  await settle(tester);
}

Future<void> _next(WidgetTester tester) async {
  await tester.tap(find.byType(FilledButton));
  await settle(tester);
}

void main() {
  for (final language in ['en', 'ar']) {
    testWidgets('step 3 at 390 wide ($language): the PIN and fingerprint '
        'titles are one line each, with no value text', (tester) async {
      await _pump(tester, language, const Size(390, 844));
      await _next(tester);
      await _next(tester);

      final rows = tester.widgetList<NavRow>(find.byType(NavRow)).toList();
      expect(rows, hasLength(2));
      for (final row in rows) {
        expect(row.value, isNull);
        // One 16/24 line, not two.
        expect(tester.getSize(find.text(row.title)).height, lessThan(30));
      }
    });
  }

  double markTop(WidgetTester tester) =>
      tester.getTopLeft(find.byType(QirshMark)).dy;

  double coinTop(WidgetTester tester) => tester
      .getTopLeft(
        find.descendant(
          of: find.byType(CoinMark),
          matching: find.byType(Container),
        ),
      )
      .dy;

  testWidgets('the mark sits 96 from the screen top on step 1, the coin 120 on '
      'step 3, as the canvas', (tester) async {
    await _pump(tester, 'en', const Size(390, 844));
    expect(markTop(tester), 96);
    await _next(tester);
    await _next(tester);
    expect(coinTop(tester), 120);
  });

  testWidgets('on 320x568 the gap shrinks and Continue stays on screen', (
    tester,
  ) async {
    await _pump(tester, 'en', const Size(320, 568));
    expect(markTop(tester), allOf(lessThan(96), greaterThanOrEqualTo(32)));
    final button = tester.getRect(find.byType(FilledButton));
    expect(button.bottom, lessThanOrEqualTo(568));
    expect(button.height, 52);
    await _next(tester);
    await _next(tester);
    expect(coinTop(tester), lessThan(120));
    expect(tester.getRect(find.byType(FilledButton)).bottom, lessThan(568));
  });
}
