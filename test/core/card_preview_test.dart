import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/widgets/card_preview.dart';

import '../widget_helpers.dart';

/// CardPreview in English (LTR) and Arabic (RTL) at text scale 1.3 on a
/// 320-wide phone. Overflow anywhere fails the test.
void main() {
  for (final language in ['en', 'ar']) {
    testWidgets('CardPreview shows what it is given, the number left to right '
        '($language)', (tester) async {
      await pumpInLocale(
        tester,
        const CardPreview(
          icon: Icons.credit_card_outlined,
          title: 'A very long card name for a small phone',
          number: '•••• •••• •••• 4521',
          startLine: 'Limit EGP 500,000,000.00',
          endLine: 'Due on the 20th',
        ),
        language: language,
      );
      expect(find.textContaining('very long card'), findsOneWidget);
      expect(find.text('•••• •••• •••• 4521'), findsOneWidget);
      expect(find.text('Due on the 20th'), findsOneWidget);
      expect(
        tester
            .widget<Directionality>(
              find
                  .ancestor(
                    of: find.text('•••• •••• •••• 4521'),
                    matching: find.byType(Directionality),
                  )
                  .first,
            )
            .textDirection,
        TextDirection.ltr,
      );
      expect(find.byIcon(Icons.credit_card_outlined), findsOneWidget);
    });
  }
}
