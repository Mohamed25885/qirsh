import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/widgets/hero_amount_field.dart';

import '../widget_helpers.dart';

void main() {
  for (final language in ['en', 'ar']) {
    group(language, () {
      Future<TextEditingController> pump(
        WidgetTester tester,
        String setting,
      ) async {
        final controller = HeroAmountController();
        var currency = 'EGP';
        await pumpInLocale(
          tester,
          StatefulBuilder(
            builder: (context, setState) => Column(
              children: [
                HeroAmountField(
                  key: const Key('field'),
                  controller: controller,
                  currency: currency,
                ),
                TextButton(
                  onPressed: () => setState(
                    () => currency = currency == 'EGP' ? 'EUR' : 'EGP',
                  ),
                  child: const Text('swap'),
                ),
              ],
            ),
          ),
          language: language,
          phoneStorage: {'numberMarks': setting},
        );
        await tester.pumpAndSettle();
        return controller;
      }

      Future<void> swap(WidgetTester tester) async {
        await tester.tap(find.text('swap'));
        await tester.pump();
        await tester.pump();
      }

      testWidgets('Default re-renders the typed value in the new currency\'s '
          'style, keeping it', (tester) async {
        final c = await pump(tester, 'standard');
        await tester.enterText(find.byType(EditableText), '1234.50');
        expect(c.text, '1,234.50');
        await swap(tester);
        expect(c.text, '1.234,50');
        // Typing goes on in the new style.
        await tester.enterText(find.byType(EditableText), '1.234,505');
        expect(c.text, '1.234,505');
        await swap(tester);
        expect(c.text, '1,234.505');
      });

      testWidgets('a forced format leaves the text alone', (tester) async {
        final c = await pump(tester, 'dot');
        await tester.enterText(find.byType(EditableText), '1234,50');
        expect(c.text, '1.234,50');
        await swap(tester);
        expect(c.text, '1.234,50');
      });
    });
  }
}
