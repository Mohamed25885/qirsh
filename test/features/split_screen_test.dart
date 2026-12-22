import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/contact_picker.dart';
import 'package:qirsh/core/widgets/pill_button.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/bill_split.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/features/entries/entries_providers.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

String said(WidgetTester tester, Finder finder) => tester
    .widgetList<Text>(find.descendant(of: finder, matching: find.byType(Text)))
    .map((t) => t.data ?? t.textSpan!.toPlainText())
    .join(' ')
    .replaceAll(RegExp('[\u2066-\u2069]'), '');

void main() {
  Future<ProviderContainer> phone(
    WidgetTester tester, {
    bool arabic = false,
    BillSplit? draft,
    List<String> people = const [],
  }) async {
    final c = makeContainer(
      clock: FakeClock()..now = DateTime.utc(2026, 12, 22, 9),
      overrides: [contactPickerProvider.overrideWithValue(() async => 'Mona')],
    );
    await tester.runAsync(() async {
      await c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP');
      for (final name in people) {
        await c.read(peopleRepositoryProvider).named(name);
      }
      if (draft != null) await c.read(billDraftRepositoryProvider).save(draft);
    });
    await pumpQirsh(
      tester,
      c,
      textScale: 1.3,
      phoneStorage: arabic ? {'locale': 'ar'} : const {},
    );
    return c;
  }

  Future<void> see(WidgetTester tester, Finder finder) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(tester);
    await tester.ensureVisible(finder);
    await settle(tester);
  }

  Future<void> tap(WidgetTester tester, String key) async {
    await see(tester, find.byKey(Key(key)));
    await tester.tap(find.byKey(Key(key)));
    await settle(tester);
  }

  Future<void> type(WidgetTester tester, String key, String text) async {
    await see(tester, find.byKey(Key(key)));
    await tester.enterText(find.byKey(Key(key)), text);
    await settle(tester);
  }

  Future<void> openMenu(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('quickEntryAdd')));
    await settle(tester);
    await tap(tester, 'addMenu.split');
  }

  bool enabled(WidgetTester tester, String key) =>
      tester.widget<PillButton>(find.byKey(Key(key))).onPressed != null;

  Future<void> addDish(
    WidgetTester tester,
    String name,
    String price,
    List<String> eaters, {
    required int index,
    String count = '1',
  }) async {
    await tap(tester, 'addDish');
    await type(tester, 'dishName', name);
    await type(tester, 'dishCount', count);
    expect(enabled(tester, 'saveDish'), isFalse);
    await type(tester, 'dishPrice', price);
    await tap(tester, 'saveDish');
    for (final e in eaters) {
      await tap(tester, 'ate.$index.$e');
    }
  }

  for (final arabic in [false, true]) {
    testWidgets('a bill is split step by step${arabic ? ', in Arabic' : ''}', (
      tester,
    ) async {
      final c = await phone(tester, arabic: arabic, people: ['Sara']);
      final you = arabic ? 'أنت' : 'You';
      await openMenu(tester);
      expect(enabled(tester, 'splitNext'), isFalse);
      await type(tester, 'addName', 'Omar');
      await tap(tester, 'addNameButton');
      await tap(tester, 'recent.Sara');
      expect(find.byKey(const Key('recent.Sara')), findsNothing);
      await tap(tester, 'pickContact');
      expect(find.byKey(const Key('inBill.Mona')), findsOneWidget);
      await tap(tester, 'splitNext');

      expect(enabled(tester, 'splitNext'), isFalse);
      await addDish(tester, 'Koshari', '95', [], index: 0);
      expect(
        enabled(tester, 'splitNext'),
        isFalse,
        reason: 'nobody ate it yet',
      );
      await tap(tester, 'ate.0.$you');
      expect(enabled(tester, 'splitNext'), isTrue);
      await addDish(tester, 'Grill', '340', [you, 'Omar', 'Sara'], index: 1);
      await addDish(tester, 'Tahini', '60', [
        you,
        'Omar',
        'Sara',
        'Mona',
      ], index: 2);
      await addDish(
        tester,
        'Mango',
        '120',
        ['Sara', 'Mona'],
        index: 3,
        count: '2',
      );
      expect(said(tester, find.byKey(const Key('editDish.3'))), contains('×2'));
      await tap(tester, 'splitNext');

      // Egypt's 14% and 12% are there already.
      expect(
        tester.widget<Text>(find.byKey(const Key('splitSum'))).data,
        contains('EGP 785.23'),
      );
      await tap(tester, 'splitNext');
      expect(
        tester.widget<Text>(find.byKey(const Key('splitTotal'))).data,
        contains('EGP 785.23'),
      );
      final sums = c.read(entryItemsProvider).value;
      expect(sums, isEmpty);
      expect(tester.takeException(), isNull);
      await tap(tester, 'splitNext');
      expect(find.byKey(const Key('splitNext')), findsNothing);
      await tester.runAsync(() async {
        expect(await c.read(billDraftRepositoryProvider).read(), isNull);
      });
    });

    testWidgets(
      'a Partial Split must reach 100%${arabic ? ', in Arabic' : ''}',
      (tester) async {
        final c = await phone(
          tester,
          arabic: arabic,
          draft:
              BillSplit.start(
                currency: 'EGP',
                day: CalendarDay(2026, 12, 19),
              ).copyWith(
                title: 'Abou Tarek',
                step: SplitStep.dishes,
                people: const [
                  SplitPerson('s', 'Sara'),
                  SplitPerson('m', 'Mona'),
                ],
                dishes: const [
                  SplitDish(
                    name: 'Rice pudding',
                    price: 13500,
                    quantity: 3,
                    eaters: ['s', 'm'],
                  ),
                ],
              ),
        );
        await openMenu(tester);
        expect(
          find.textContaining(
            arabic
                ? 'توقف عند الأطباق'
                : 'Abou Tarek · 3 people · stopped at Dishes',
          ),
          findsOneWidget,
        );
        await tap(tester, 'continueSplit');
        await tap(tester, 'partial.0');
        await type(tester, 'part.Sara', '60');
        expect(enabled(tester, 'partialDone'), isFalse, reason: '110%');
        await type(tester, 'part.Mona', '20');
        expect(
          tester.widget<Text>(find.byKey(const Key('percentLeft'))).data,
          contains('20%'),
        );
        expect(enabled(tester, 'partialDone'), isFalse, reason: '80%');
        await type(tester, 'part.Mona', '40');
        await tap(tester, 'partialDone');
        expect(
          said(tester, find.byKey(const Key('ate.0.Sara'))),
          contains('Sara 60%'),
        );
        expect(tester.takeException(), isNull);
        await tester.runAsync(() async {
          final kept = await c.read(billDraftRepositoryProvider).read();
          expect(kept!.dishes.single.percents, {'s': 60, 'm': 40});
        });
        // Equal parts are an equal split again.
        await tap(tester, 'partial.0');
        await tap(tester, 'splitEqually');
        await tap(tester, 'partialDone');
        await tester.runAsync(() async {
          final kept = await c.read(billDraftRepositoryProvider).read();
          expect(kept!.dishes.single.percents, isNull);
        });
      },
    );
  }

  testWidgets('extras: who shares the delivery, who paid the deposit, and '
      'what cannot be', (tester) async {
    final c = await phone(
      tester,
      draft: BillSplit.start(currency: 'EGP', day: CalendarDay(2026, 12, 19))
          .copyWith(
            step: SplitStep.extras,
            people: const [SplitPerson('o', 'Omar')],
            dishes: const [
              SplitDish(name: 'Koshari', price: 10000, eaters: [splitMe, 'o']),
            ],
          ),
    );
    await openMenu(tester);
    await tap(tester, 'continueSplit');
    String total() =>
        tester.widget<Text>(find.byKey(const Key('splitSum'))).data!;
    expect(total(), contains('127.68'));
    await type(tester, 'extra.tax', '1000');
    expect(enabled(tester, 'splitNext'), isFalse);
    await type(tester, 'extra.tax', '0');
    expect(total(), contains('112.00'));
    await type(tester, 'extra.discount', '100.01');
    expect(enabled(tester, 'splitNext'), isFalse);
    await type(tester, 'extra.discount', '');
    await type(tester, 'extra.delivery', '10');
    await tap(tester, 'delivery.You');
    await type(tester, 'extra.deposit', '70');
    expect(enabled(tester, 'splitNext'), isFalse, reason: 'nobody paid it');
    await tap(tester, 'deposit.Omar');
    await tap(tester, 'splitNext');
    // Omar: 56 of the dish and service, the delivery, less the deposit.
    expect(
      said(tester, find.byKey(const Key('share.o'))),
      allOf(contains('Paid EGP 70.00 deposit'), contains('Gets back EGP 4')),
    );
    expect(said(tester, find.byKey(const Key('share.me'))), contains('EGP 56'));
    expect(tester.takeException(), isNull);
    // Back goes a step back; the draft is kept when it is closed.
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byKey(const Key('extra.tax')), findsOneWidget);
    await tap(tester, 'closeSplit');
    await tester.runAsync(() async {
      final kept = await c.read(billDraftRepositoryProvider).read();
      expect((kept!.step, kept.deposit), (SplitStep.extras, 7000));
    });
    await openMenu(tester);
    await tap(tester, 'splitStartOver');
    expect(find.byKey(const Key('inBill.Omar')), findsNothing);
  });

  testWidgets('another currency brings its own tax, and a dish can be deleted '
      'and brought back', (tester) async {
    await phone(
      tester,
      draft: BillSplit.start(currency: 'EGP', day: CalendarDay(2026, 12, 19))
          .copyWith(
            step: SplitStep.dishes,
            people: const [SplitPerson('o', 'Omar')],
            dishes: const [
              SplitDish(name: 'Pho', price: 1000, eaters: [splitMe, 'o']),
            ],
          ),
    );
    await openMenu(tester);
    await tap(tester, 'continueSplit');
    await tap(tester, 'deleteDish.0');
    expect(find.byKey(const Key('dish.0')), findsNothing);
    await tester.tap(find.text('Undo'));
    await settle(tester);
    expect(find.byKey(const Key('dish.0')), findsOneWidget);
    await tester.tap(find.byKey(const Key('splitMenu')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('splitCurrency')));
    await settle(tester);
    await tester.enterText(find.byType(TextField).last, 'USD');
    await settle(tester);
    await tester.tap(find.textContaining('USD').last);
    await settle(tester);
    expect(
      said(tester, find.byKey(const Key('dish.0'))),
      contains('USD 10.00'),
    );
    await tap(tester, 'splitNext');
    expect(
      tester.widget<Text>(find.byKey(const Key('splitSum'))).data,
      contains('USD 10.00'),
    );
  });
}
