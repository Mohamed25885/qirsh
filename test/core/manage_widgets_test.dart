import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/theme.dart';
import 'package:qirsh/core/widgets/colour_swatch_picker.dart';
import 'package:qirsh/core/widgets/icon_picker.dart';
import 'package:qirsh/core/widgets/tag_chip.dart';
import 'package:qirsh/data/tables.dart';

import '../widget_helpers.dart';

/// The pickers and the Tag chip, in English (LTR) and Arabic (RTL) on a
/// 320x568 phone at text scale 1.3. Overflow anywhere fails the test.
void main() {
  test('the swatches and icons are the fixed sets, with no red or pink', () {
    expect(categoryColours, hasLength(12));
    expect(categoryColourValues, hasLength(12));
    expect(categoryIcons.keys.toList(), categoryIconKeys);
    expect(categoryIcons, hasLength(24));
    for (final c in categoryColours) {
      final hsl = HSLColor.fromColor(c);
      final redOrPink = hsl.hue < 20 || hsl.hue > 300;
      expect(redOrPink && hsl.saturation > 0.3, isFalse, reason: '$c');
    }
    // Each built-in default is one of the swatches and one of the icons.
    for (final v in builtInColours.values) {
      expect(categoryColours, contains(v));
    }
    for (final k in builtInIconKeys.values) {
      expect(categoryIcons, contains(k));
    }
  });

  for (final (language, dir) in [
    ('en', TextDirection.ltr),
    ('ar', TextDirection.rtl),
  ]) {
    group('$language $dir', () {
      Future<void> pump(WidgetTester tester, Widget child) =>
          pumpInLocale(tester, child, language: language);

      testWidgets('ColourSwatchPicker shows 12 swatches and picks one', (
        tester,
      ) async {
        Color? picked;
        await pump(
          tester,
          Padding(
            padding: const EdgeInsets.all(20),
            child: ColourSwatchPicker(
              selected: categoryColours[6],
              onChanged: (c) => picked = c,
            ),
          ),
        );
        expect(find.byType(GestureDetector), findsNWidgets(12));
        // Only the chosen one carries the check.
        expect(find.byIcon(Icons.check), findsOneWidget);
        expect(
          tester.getSize(find.byType(GestureDetector).first),
          const Size(44, 44),
        );
        await tester.tap(find.byType(GestureDetector).at(2));
        expect(picked, categoryColours[2]);
        // The first swatch is on the reading-direction start.
        final first = tester.getCenter(find.byType(GestureDetector).first).dx;
        final last = tester.getCenter(find.byType(GestureDetector).at(5)).dx;
        expect(first < last, dir == TextDirection.ltr);
      });

      testWidgets('IconPicker shows 24 icons and picks one', (tester) async {
        String? picked;
        await pump(
          tester,
          Padding(
            padding: const EdgeInsets.all(20),
            child: IconPicker(
              selected: 'dumbbell',
              colour: categoryColours[6],
              onChanged: (k) => picked = k,
            ),
          ),
        );
        for (final icon in categoryIcons.values) {
          expect(find.byIcon(icon), findsOneWidget);
        }
        await tester.tap(find.byIcon(categoryIcons['bus']!));
        expect(picked, 'bus');
      });

      testWidgets('TagChip shows its name, and a long one is cut', (
        tester,
      ) async {
        await pump(
          tester,
          const Column(
            children: [
              TagChip(name: 'work', colour: Color(0xFF2F80ED)),
              TagChip(
                name: 'a very long tag name that cannot fit on a small phone',
                colour: Color(0xFF00897B),
                large: true,
              ),
            ],
          ),
        );
        expect(find.text('work'), findsOneWidget);
        expect(tester.getSize(find.byType(TagChip).first).height, 32);
        expect(tester.getSize(find.byType(TagChip).last).height, 44);
        expect(
          tester.getSize(find.byType(TagChip).last).width,
          lessThanOrEqualTo(320),
        );
      });
    });
  }
}
