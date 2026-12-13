import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/motion/motion.dart';
import 'package:qirsh/core/theme.dart';
import 'package:qirsh/core/widgets/big_money.dart';
import 'package:qirsh/core/widgets/captioned_field.dart';
import 'package:qirsh/core/widgets/coin_mark.dart';
import 'package:qirsh/core/widgets/confirm_sheet.dart';
import 'package:qirsh/core/widgets/pill_button.dart';
import 'package:qirsh/core/widgets/radio_option.dart';
import 'package:qirsh/core/widgets/step_dots.dart';
import 'package:qirsh/core/widgets/rows.dart';
import 'package:qirsh/core/widgets/segmented_control.dart';
import 'package:qirsh/core/widgets/widgets.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/rate.dart';

import '../widget_helpers.dart';

/// Each shared component from the component sheet, shown in English (LTR)
/// and Arabic (RTL) at text scale 1.3. Overflow anywhere fails the test.
void main() {
  for (final (language, dir) in [
    ('en', TextDirection.ltr),
    ('ar', TextDirection.rtl),
  ]) {
    group('$language $dir', () {
      Future<void> pump(WidgetTester tester, Widget child) =>
          pumpInLocale(tester, child, language: language);

      testWidgets('BigMoney: a light figure, code and cents smaller', (
        tester,
      ) async {
        await pump(tester, BigMoney(Money(785000, 'EGP')));
        final span = tester.widget<RichText>(find.byType(RichText).first).text;
        expect(span.toPlainText(), contains('7,850'));
        final style = (span as TextSpan).style!;
        expect(style.fontWeight, FontWeight.w300);
        expect(style.fontSize, 52);
        // Under the hero a negative amount is words, never a sign.
        await pump(tester, BigMoney(Money(-1250, 'EGP'), size: 34));
        expect(find.textContaining('-'), findsNothing);
        final small = tester.widget<RichText>(find.byType(RichText).first);
        expect((small.text as TextSpan).style!.fontSize, 34);
      });

      testWidgets('DisplayCurrencyLine: a muted 13, whole units, one space', (
        tester,
      ) async {
        await pump(
          tester,
          DisplayCurrencyLine(
            Money(2500000, 'EGP'),
            currency: 'USD',
            rate: Rate.tryParse('0.02')!,
          ),
        );
        final text = tester.widget<Text>(find.textContaining('USD'));
        expect(text.data, contains('USD 500'));
        expect(text.style!.fontSize, 13);
        expect(
          text.style!.color,
          qirshTheme(Brightness.dark).colorScheme.onSurfaceVariant,
        );
      });

      testWidgets('PillButton: primary, outlined and amber destructive', (
        tester,
      ) async {
        var taps = 0;
        await pump(
          tester,
          Column(
            children: [
              PillButton(label: 'Save', onPressed: () => taps++),
              const PillButton(label: 'Later', kind: PillKind.outlined),
              PillButton(
                label: 'Wipe',
                kind: PillKind.destructive,
                onPressed: () {},
              ),
            ],
          ),
        );
        await tester.tap(find.text('Save'));
        expect(taps, 1);
        expect(tester.getSize(find.byType(FilledButton).first).height, 52);
        expect(find.byType(OutlinedButton), findsOneWidget);
        final wipe = tester.widget<FilledButton>(
          find.widgetWithText(FilledButton, 'Wipe'),
        );
        expect(wipe.style!.backgroundColor!.resolve({}), QirshColours.amber);
        expect(
          wipe.style!.foregroundColor!.resolve({}),
          QirshColours.textOnLight,
        );
      });

      testWidgets('PillButton: ghost is a borderless 52-high text pill', (
        tester,
      ) async {
        var taps = 0;
        await pump(
          tester,
          PillButton(
            label: 'Not now',
            kind: PillKind.ghost,
            onPressed: () => taps++,
          ),
        );
        await tester.tap(find.text('Not now'));
        expect(taps, 1);
        final button = find.byType(TextButton);
        expect(tester.getSize(button).height, 52);
        expect(tester.getSize(button).width, greaterThan(250));
        final style = tester.widget<TextButton>(button).style!;
        expect(style.shape!.resolve({}), isA<StadiumBorder>());
        expect(style.side?.resolve({}), anyOf(isNull, BorderSide.none));
        expect(
          style.foregroundColor!.resolve({}),
          qirshTheme(Brightness.dark).colorScheme.primary,
        );
      });

      testWidgets('CoinMark: the 88 navy-06 coin with the drawn glyph, or a '
          'quiet circle with an icon', (tester) async {
        await pump(tester, const CoinMark());
        final disc = find.descendant(
          of: find.byType(CoinMark),
          matching: find.byType(Container),
        );
        expect(tester.getSize(disc), const Size(88, 88));
        final coin = tester.widget<Container>(disc);
        expect((coin.decoration! as BoxDecoration).color, QirshColours.navy06);
        expect(
          tester.getSize(
            find.descendant(
              of: find.byType(CoinMark),
              matching: find.byType(CustomPaint),
            ),
          ),
          const Size.square(44),
        );
        expect(find.byType(Icon), findsNothing);

        await pump(tester, const CoinMark(icon: Icons.shield_outlined));
        expect(find.byIcon(Icons.shield_outlined), findsOneWidget);
      });

      testWidgets('SegmentedControl: the picked segment is filled', (
        tester,
      ) async {
        String? picked;
        await pump(
          tester,
          SegmentedControl<String>(
            selected: 'a',
            onChanged: (v) => picked = v,
            options: const [
              SegmentedOption('a', 'Daily'),
              SegmentedOption('b', 'Calendar'),
              SegmentedOption('c', 'Monthly', enabled: false),
            ],
          ),
        );
        final scheme = qirshTheme(Brightness.dark).colorScheme;
        // The fill is one tile under the picked segment's label.
        final tile = find.descendant(
          of: find.byType(SlidingFill),
          matching: find.byType(DecoratedBox),
        );
        expect(
          (tester.widget<DecoratedBox>(tile).decoration as BoxDecoration).color,
          scheme.secondaryContainer,
        );
        bool under(String label) =>
            tester.getRect(tile).contains(tester.getCenter(find.text(label)));
        expect(under('Daily'), isTrue);
        expect(under('Calendar'), isFalse);
        await tester.tap(find.text('Calendar'));
        expect(picked, 'b');
        picked = null;
        await tester.tap(find.text('Monthly'));
        expect(picked, isNull);
        final text = tester.widget<Text>(find.text('Daily'));
        expect(text.style!.fontWeight, FontWeight.w600);
      });

      testWidgets('SegmentedControl: the fill slides to the new pick', (
        tester,
      ) async {
        final selected = ValueNotifier('a');
        addTearDown(selected.dispose);
        await pump(
          tester,
          ValueListenableBuilder(
            valueListenable: selected,
            builder: (_, v, _) => SegmentedControl<String>(
              selected: v,
              onChanged: (_) {},
              options: const [
                SegmentedOption('a', 'Daily'),
                SegmentedOption('b', 'Calendar'),
              ],
            ),
          ),
        );
        final tile = find.descendant(
          of: find.byType(SlidingFill),
          matching: find.byType(DecoratedBox),
        );
        final from = tester.getRect(tile).left;
        selected.value = 'b';
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        final mid = tester.getRect(tile).left;
        await tester.pumpAndSettle();
        final to = tester.getRect(tile).left;
        // Part way between the two segments, not jumped.
        expect(mid, isNot(from));
        expect(mid, isNot(to));
        expect((mid - from).sign, (to - from).sign);
        expect(
          tester
              .getRect(tile)
              .contains(tester.getCenter(find.text('Calendar'))),
          isTrue,
        );
      });

      testWidgets('Switch: off is an outlined empty track', (tester) async {
        await pump(
          tester,
          Row(
            children: [
              Switch(value: false, onChanged: (_) {}),
              Switch(value: true, onChanged: (_) {}),
            ],
          ),
        );
        final scheme = qirshTheme(Brightness.dark).colorScheme;
        final off = tester.widget<Switch>(find.byType(Switch).first);
        final theme = Theme.of(tester.element(find.byType(Switch).first));
        expect(off.value, isFalse);
        expect(theme.switchTheme.trackColor!.resolve({}), Colors.transparent);
        expect(
          theme.switchTheme.trackOutlineColor!.resolve({}),
          scheme.onSurfaceVariant,
        );
        expect(
          theme.switchTheme.thumbColor!.resolve({}),
          scheme.onSurfaceVariant,
        );
        expect(
          theme.switchTheme.trackColor!.resolve({WidgetState.selected}),
          scheme.primary,
        );
      });

      testWidgets('Badge: primary on onPrimary, never amber', (tester) async {
        await pump(
          tester,
          const Badge(label: Text('3'), child: Icon(Icons.inbox_outlined)),
        );
        final scheme = qirshTheme(Brightness.dark).colorScheme;
        final badge = tester.widget<Badge>(find.byType(Badge));
        final theme = Theme.of(tester.element(find.byType(Badge)));
        expect(badge.backgroundColor, isNull);
        expect(theme.badgeTheme.backgroundColor, scheme.primary);
        expect(theme.badgeTheme.backgroundColor, isNot(QirshColours.amber));
        expect(theme.badgeTheme.textColor, scheme.onPrimary);
        expect(theme.badgeTheme.largeSize, 20);
        expect(find.text('3'), findsOneWidget);
      });

      testWidgets('RadioOption: a large card, the chosen one filled with a '
          'check', (tester) async {
        var taps = 0;
        await pump(
          tester,
          Column(
            children: [
              RadioOption(
                title: 'English',
                subtitle: 'Left to right',
                selected: true,
                onTap: () => taps++,
              ),
              RadioOption(
                title: 'Other',
                selected: false,
                onTap: () => taps += 10,
              ),
            ],
          ),
        );
        final scheme = qirshTheme(Brightness.dark).colorScheme;
        BoxDecoration card(String title) =>
            tester
                    .widget<Ink>(
                      find.ancestor(
                        of: find.text(title),
                        matching: find.byType(Ink),
                      ),
                    )
                    .decoration!
                as BoxDecoration;
        expect(card('English').color, scheme.secondaryContainer);
        expect((card('English').border! as Border).top.width, 2);
        expect((card('English').border! as Border).top.color, scheme.primary);
        expect(card('Other').color, isNull);
        expect((card('Other').border! as Border).top.width, 1);
        expect(find.byIcon(Icons.check), findsOneWidget);
        expect(find.text('Left to right'), findsOneWidget);
        expect(
          tester.getSemantics(find.text('English')),
          isSemantics(isInMutuallyExclusiveGroup: true, hasCheckedState: true),
        );
        await tester.tap(find.text('Other'));
        expect(taps, 10);
      });

      testWidgets('StepDots: the current step is a wide dot, labelled', (
        tester,
      ) async {
        await pump(tester, const StepDots(count: 3, current: 1));
        final sizes = [
          for (final box in tester.widgetList<Container>(
            find.descendant(
              of: find.byType(StepDots),
              matching: find.byType(Container),
            ),
          ))
            box.constraints!.maxWidth,
        ];
        expect(sizes, [8, 22, 8]);
        expect(find.bySemanticsLabel(RegExp('2')), findsWidgets);
      });

      testWidgets('CaptionedField: a caption over a field, amber error', (
        tester,
      ) async {
        await pump(
          tester,
          Column(
            children: [
              CaptionedField(caption: 'Name', child: const TextField()),
              CaptionedField(
                caption: 'Statement Day',
                errorText: 'Enter a day from 1 to 31',
                child: const TextField(),
              ),
            ],
          ),
        );
        expect(find.text('NAME'), findsOneWidget);
        expect(find.text('STATEMENT DAY'), findsOneWidget);
        final error = tester.widget<Text>(
          find.text('Enter a day from 1 to 31'),
        );
        expect(error.style!.color, QirshColours.amber);
        expect(error.style!.fontSize, 12);
      });

      testWidgets('CaptionedField: a form error on a TextFormField is amber', (
        tester,
      ) async {
        final form = GlobalKey<FormState>();
        await pump(
          tester,
          Form(
            key: form,
            child: CaptionedField(
              caption: 'Day',
              child: TextFormField(validator: (_) => 'Nope'),
            ),
          ),
        );
        form.currentState!.validate();
        await tester.pump();
        final error = tester.widget<Text>(find.text('Nope'));
        expect(error.style!.color, QirshColours.amber);
      });

      testWidgets('NavRow: title, value, chevron; tapping it calls back', (
        tester,
      ) async {
        var taps = 0;
        await pump(
          tester,
          InsetGroupedRows(
            children: [
              NavRow(
                icon: Icons.event_outlined,
                title: 'Coverage',
                value: 'Just the Paid Date',
                onTap: () => taps++,
              ),
              NavRow(title: 'Tags', subtitle: 'None', onTap: () {}),
            ],
          ),
        );
        await tester.tap(find.text('Coverage'));
        expect(taps, 1);
        expect(find.text('None'), findsOneWidget);
        // The chevron turns to face the reading direction.
        final chevron = tester.widget<Icon>(
          find.byIcon(Icons.chevron_right).first,
        );
        expect(chevron.icon!.matchTextDirection, isTrue);
      });

      testWidgets('NavRow: a subtitleWidget replaces the subtitle', (
        tester,
      ) async {
        await pump(
          tester,
          InsetGroupedRows(
            children: [
              NavRow(
                title: 'Refund of',
                subtitle: 'plain',
                subtitleWidget: const Text('rich'),
                onTap: () {},
              ),
            ],
          ),
        );
        expect(find.text('rich'), findsOneWidget);
        expect(find.text('plain'), findsNothing);
      });

      testWidgets(
        'PillButton: compact is shorter than the 52 pill, not full width',
        (tester) async {
          await pump(
            tester,
            const Center(child: PillButton(label: "Confirm", compact: true)),
          );
          final size = tester.getSize(find.byType(FilledButton));
          expect(size.height, lessThan(52)); // 40 plus the tap target
          expect(size.width, lessThan(200));
        },
      );

      testWidgets('ToggleRow: the whole row flips the switch', (tester) async {
        var on = false;
        await pump(
          tester,
          StatefulBuilder(
            builder: (context, setState) => ToggleRow(
              title: 'Location-Based Currency',
              value: on,
              onChanged: (v) => setState(() => on = v),
            ),
          ),
        );
        await tester.tap(find.text('Location-Based Currency'));
        await tester.pump();
        expect(on, isTrue);
        expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
      });

      testWidgets('ConfirmSheet: amber confirm, never red; Cancel pops false', (
        tester,
      ) async {
        bool? result;
        await pump(
          tester,
          Builder(
            builder: (context) => TextButton(
              onPressed: () async => result = await showConfirmSheet(
                context,
                title: 'Delete Gym?',
                message: '14 Entries move to Other.',
                confirmLabel: 'Delete and move',
                cancelLabel: 'Cancel',
              ),
              child: const Text('open'),
            ),
          ),
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        expect(find.text('Delete Gym?'), findsOneWidget);
        expect(find.text('14 Entries move to Other.'), findsOneWidget);
        final button = tester.widget<FilledButton>(
          find.widgetWithText(FilledButton, 'Delete and move'),
        );
        expect(button.style!.backgroundColor!.resolve({}), QirshColours.amber);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(result, isFalse);

        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete and move'));
        await tester.pumpAndSettle();
        expect(result, isTrue);
      });
    });
  }

  testWidgets('light theme: an error is amber-dark', (tester) async {
    await pumpInArabic(
      tester,
      CaptionedField(
        caption: 'Day',
        errorText: 'Nope',
        child: const TextField(),
      ),
      brightness: Brightness.light,
    );
    final error = tester.widget<Text>(find.text('Nope'));
    expect(error.style!.color, QirshColours.amberDark);
  });
}
