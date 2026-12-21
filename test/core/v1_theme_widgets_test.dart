import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/theme.dart';
import 'package:qirsh/core/widgets/conflict_pair.dart';
import 'package:qirsh/core/widgets/pin_stepper.dart';
import 'package:qirsh/core/widgets/projected_bar.dart';
import 'package:qirsh/core/widgets/strength_meter.dart';
import 'package:qirsh/core/widgets/true_cost_card.dart';

import '../widget_helpers.dart';

void main() {
  testWidgets('StrengthMeter fills segments in primary and shows the word', (
    tester,
  ) async {
    await pumpInArabic(
      tester,
      const StrengthMeter(filled: 3, label: 'قوية'),
    );
    final context = tester.element(find.byType(StrengthMeter));
    final scheme = Theme.of(context).colorScheme;
    final colours = [
      for (var i = 0; i < 4; i++)
        (tester
                    .widget<Container>(
                      find.byKey(Key('strengthSegment.$i')),
                    )
                    .decoration
                as BoxDecoration)
            .color,
    ];
    expect(colours.sublist(0, 3), everyElement(scheme.primary));
    expect(colours.last, scheme.surfaceContainerHigh);
    expect(find.text('قوية'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('PinStepper marks the current step pill', (tester) async {
    await pumpInArabic(
      tester,
      const PinStepper(steps: ['الحالي', 'جديد', 'تأكيد'], current: 1),
    );
    final scheme = Theme.of(
      tester.element(find.byType(PinStepper)),
    ).colorScheme;
    BoxDecoration deco(int i) =>
        tester.widget<Container>(find.byKey(Key('pinStep.$i'))).decoration
            as BoxDecoration;
    expect(deco(0).color, Colors.transparent);
    expect(deco(1).color, scheme.secondaryContainer);
    expect(deco(2).color, Colors.transparent);
    expect(
      tester.widget<Text>(find.text('جديد')).style!.fontWeight,
      FontWeight.w600,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('PinDots fills, outlines, and turns amber on a mismatch', (
    tester,
  ) async {
    await pumpInArabic(
      tester,
      const PinDots(filled: 1, hint: 'من 4 إلى 6 أرقام'),
    );
    BoxDecoration deco(int i) =>
        tester.widget<Container>(find.byKey(Key('pinDot.$i'))).decoration
            as BoxDecoration;
    final scheme = Theme.of(
      tester.element(find.byType(PinDots)),
    ).colorScheme;
    expect(deco(0).color, scheme.primary);
    expect(deco(1).color, isNull);
    expect(deco(1).border, isNotNull);
    expect(find.text('من 4 إلى 6 أرقام'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('PinDots mismatch fills every dot and line in amber', (
    tester,
  ) async {
    await pumpInArabic(
      tester,
      const PinDots(
        filled: 0,
        mismatch: true,
        message: 'الرمزان غير متطابقين',
      ),
    );
    final scheme = Theme.of(
      tester.element(find.byType(PinDots)),
    ).colorScheme;
    for (var i = 0; i < 4; i++) {
      final deco =
          tester.widget<Container>(find.byKey(Key('pinDot.$i'))).decoration
              as BoxDecoration;
      expect(deco.color, scheme.error);
    }
    expect(
      tester.widget<Text>(find.text('الرمزان غير متطابقين')).style!.color,
      scheme.error,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('ProjectedBar fills confirmed and striped Pending widths', (
    tester,
  ) async {
    await pumpInArabic(
      tester,
      const SizedBox(
        width: 200,
        child: ProjectedBar(confirmed: 0.5, projected: 0.25),
      ),
    );
    expect(find.byKey(const Key('projectedBar.confirmed')), findsOneWidget);
    expect(find.byKey(const Key('projectedBar.projected')), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const Key('projectedBar.confirmed'))).width,
      100,
    );
    expect(
      tester.getSize(find.byKey(const Key('projectedBar.projected'))).width,
      50,
    );
    expect(
      tester.getSize(find.byKey(const Key('projectedBar.confirmed'))).height,
      6,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('TrueCostCard shows the percent, explanation and notes in navy', (
    tester,
  ) async {
    await pumpInLocale(
      tester,
      TrueCostCard(
        percent: '31.7%',
        suffix: 'a year',
        explanation: Text.rich(
          TextSpan(
            children: [
              const TextSpan(text: 'Quoted as '),
              const TextSpan(
                text: '18% flat',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const TextSpan(text: '. A flat rate costs more.'),
            ],
          ),
        ),
        notes: const ['Interest EGP 6,480', 'Total EGP 42,480'],
      ),
      language: 'en',
    );
    expect(find.text('TRUE COST'), findsOneWidget);
    expect(
      find.textContaining('31.7%', findRichText: true),
      findsOneWidget,
    );
    expect(find.textContaining('18% flat', findRichText: true), findsOneWidget);
    expect(find.text('Interest EGP 6,480'), findsOneWidget);
    final card = tester.widget<Container>(
      find.byKey(const Key('trueCostCard')),
    );
    expect(
      (card.decoration! as BoxDecoration).color,
      QirshColours.navy06,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('ConflictPair shows both sides, flag and borders', (
    tester,
  ) async {
    await pumpInLocale(
      tester,
      ConflictPair(
        thisPhone: const ConflictSide(
          label: 'This phone',
          flagged: true,
          lines: ['EGP 180.00', 'Cash · EGP', 'Food', 'Edited 10 Dec, 21:40'],
        ),
        backup: const ConflictSide(
          label: 'Backup',
          highlighted: true,
          lines: ['EGP 210.00', 'Cash · EGP', 'Food', 'Edited 11 Dec, 09:05'],
        ),
        note: "The whole record is kept as one; fields aren't mixed.",
      ),
      language: 'en',
    );
    expect(find.text('THIS PHONE'), findsOneWidget);
    expect(find.text('BACKUP'), findsOneWidget);
    expect(find.text('Flagged'), findsOneWidget);
    expect(find.text("The whole record is kept as one; fields aren't mixed."), findsOneWidget);
    final scheme = Theme.of(
      tester.element(find.byType(ConflictPair)),
    ).colorScheme;
    BoxDecoration deco(String side) =>
        tester
                .widget<Container>(find.byKey(Key('conflict.$side')))
                .decoration
            as BoxDecoration;
    final phoneBorder = deco('thisPhone').border! as Border;
    final backupBorder = deco('backup').border! as Border;
    expect(phoneBorder.top.width, 1);
    expect(phoneBorder.top.color, scheme.outline);
    expect(backupBorder.top.width, 2);
    expect(backupBorder.top.color, scheme.primary);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TrueCostCard and ConflictPair fit Arabic at 1.3x', (
    tester,
  ) async {
    await pumpInArabic(
      tester,
      SingleChildScrollView(
        child: Column(
          children: [
            TrueCostCard(
              percent: '31.7%',
              suffix: 'سنويًا',
              explanation: const Text('نص'),
              notes: const ['EGP 6,480', 'EGP 42,480'],
            ),
            ConflictPair(
              thisPhone: const ConflictSide(
                label: 'هذا الهاتف',
                flagged: true,
                lines: ['EGP 180.00', 'نقد · EGP', 'طعام'],
              ),
              backup: const ConflictSide(
                label: 'النسخة الاحتياطية',
                highlighted: true,
                lines: ['EGP 210.00', 'نقد · EGP', 'طعام'],
              ),
              note: 'يُحفظ السجل كاملًا كواحد',
            ),
          ],
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('التكلفة الحقيقية'.toUpperCase()), findsOneWidget);
    expect(find.text('مُعلَّم'), findsOneWidget);
  });
}
