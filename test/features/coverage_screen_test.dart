import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/widgets/rows.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/coverage.dart';
import 'package:qirsh/domain/entry_item.dart';
import 'package:qirsh/features/entries/entries_providers.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

Future<ProviderContainer> start(WidgetTester tester, String locale) async {
  final c = makeContainer();
  await tester.runAsync(
    () => c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP'),
  );
  await pumpQirsh(tester, c, textScale: 1.3, phoneStorage: {'locale': locale});
  return c;
}

Future<void> show(WidgetTester tester, Finder f) async {
  await tester.scrollUntilVisible(
    f,
    100,
    scrollable: find.byType(Scrollable).first,
  );
  await settle(tester);
}

/// Scrolls the Category grid clear of the pinned Save button.
Future<void> pickCategory(WidgetTester tester, String name) async {
  await show(tester, find.text(name));
  while (tester.getCenter(find.text(name)).dy > 380) {
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -60));
    await settle(tester);
  }
  await tester.tap(find.text(name));
  await settle(tester);
}

void main() {
  testWidgets('lodging starts in Nights, can switch to Days, and is saved', (
    tester,
  ) async {
    final c = await start(tester, 'en');
    await tester.tap(find.byTooltip('Log Expense'));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('amount')), '400');
    await tester.enterText(find.byKey(const Key('title')), 'Test');
    await pickCategory(tester, 'Lodging');
    await show(tester, find.byKey(const Key('coverage')));
    expect(find.text('Just the Paid Date'), findsOneWidget);

    await tester.tap(find.byKey(const Key('coverage')));
    await settle(tester);
    // Lodging counts Nights: Paid Date 12 Dec to 13 Dec is one night.
    expect(find.text('1 night'), findsOneWidget);
    await tester.tap(find.text('Days'));
    await settle(tester);
    expect(find.text('2 days'), findsOneWidget);
    await tester.tap(find.text('Nights'));
    await settle(tester);
    expect(find.text('1 night'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await settle(tester);
    expect(find.textContaining('1 night'), findsOneWidget);

    await tester.tap(find.text('Save'));
    await settle(tester);
    final items = await tester.runAsync(
      () => latest<List<EntryItem>>(c, entryItemsProvider.future),
    );
    expect(
      items!.single.coverage,
      Coverage(
        CalendarDay(2026, 12, 12),
        CalendarDay(2026, 12, 13),
        CoverageUnit.nights,
      ),
    );
  });

  testWidgets('another Category starts in Days', (tester) async {
    await start(tester, 'en');
    await tester.tap(find.byTooltip('Log Expense'));
    await settle(tester);
    await show(tester, find.byKey(const Key('coverage')));
    await tester.tap(find.byKey(const Key('coverage')));
    await settle(tester);
    expect(find.text('2 days'), findsOneWidget);
  });

  testWidgets('the Coverage sheet works in Arabic at 320x568, 1.3x text', (
    tester,
  ) async {
    await start(tester, 'ar');
    await tester.tap(find.byTooltip('تسجيل مصروف'));
    await settle(tester);
    await pickCategory(tester, 'سكن');
    await show(tester, find.byKey(const Key('coverage')));
    await tester.tap(find.byKey(const Key('coverage')));
    await settle(tester);
    expect(find.text('ليلة'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byKey(const Key('coverageUnit')))),
      TextDirection.rtl,
    );
    await tester.tap(find.text('أيام'));
    await settle(tester);
    expect(find.text('يومان'), findsOneWidget);
  });

  testWidgets('changing the Paid Date leaves the Coverage as it was', (
    tester,
  ) async {
    final c = await start(tester, 'en');
    await tester.tap(find.byTooltip('Log Expense'));
    await settle(tester);
    await show(tester, find.byKey(const Key('coverage')));
    await tester.tap(find.byKey(const Key('coverage')));
    await settle(tester);
    await tester.tap(find.text('Done'));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('amount')), '400');
    await tester.enterText(find.byKey(const Key('title')), 'Test');
    String coverageText() =>
        tester.widget<NavRow>(find.byKey(const Key('coverage'))).subtitle!;
    final before = coverageText();
    expect(find.textContaining('2 days'), findsOneWidget);

    // A pre-paid stay can start on any day, so the Paid Date moves alone.
    // Scroll to the end, clear of the pinned Save button.
    // (Bounded: at the end of the list the row may rest a little lower.)
    for (
      var i = 0;
      i < 20 && tester.getCenter(find.text('Paid Date')).dy > 410;
      i++
    ) {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -60));
      await settle(tester);
    }
    // The taller shared rows moved the layout; the loop must have arrived.
    // At the end of the list it rests near 491, so 500 is the ceiling.
    expect(tester.getCenter(find.text('Paid Date')).dy, lessThanOrEqualTo(500));
    expect(find.text('Paid Date').hitTestable(), findsOneWidget);
    await tester.tap(find.text('Paid Date'));
    await settle(tester);
    await tester.tap(find.text('20'));
    await tester.tap(find.text('OK'));
    await settle(tester);
    await show(tester, find.byKey(const Key('coverage')));
    expect(coverageText(), before);
    expect(find.textContaining('2 days'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await settle(tester);
    final e = (await tester.runAsync(
      () => latest<List<EntryItem>>(c, entryItemsProvider.future),
    ))!.single;
    expect(e.paidDate, CalendarDay(2026, 12, 20));
    expect(e.coverage!.start, CalendarDay(2026, 12, 12));
  });

  testWidgets('the Edit screen switches the unit and clears the Coverage', (
    tester,
  ) async {
    final c = await start(tester, 'en');
    await tester.runAsync(() async {
      final food = (await latest(c, categoriesProvider.future)).first.id;
      await c
          .read(entriesRepositoryProvider)
          .logExpense(
            title: 'Lunch',
            accountId: AccountsRepository.cashWalletId('EGP'),
            amount: Money(40000, 'EGP'),
            categoryId: food,
            paidDate: CalendarDay(2026, 12, 12),
            coverage: Coverage(
              CalendarDay(2026, 12, 14),
              CalendarDay(2026, 12, 18),
              CoverageUnit.nights,
            ),
          );
    });
    Future<Coverage?> stored() async => (await tester.runAsync(
      () => latest<List<EntryItem>>(c, entryItemsProvider.future),
    ))!.single.coverage;
    Future<void> edit() async {
      await tester.tap(find.byTooltip('Entries'));
      await settle(tester);
      await tester.tap(find.text('Lunch'));
      await settle(tester);
      await show(tester, find.byKey(const Key('coverage')));
    }

    await edit();
    expect(find.textContaining('4 nights'), findsOneWidget);
    await tester.tap(find.byKey(const Key('coverage')));
    await settle(tester);
    await tester.tap(find.text('Days'));
    await settle(tester);
    await tester.tap(find.text('Done'));
    await settle(tester);
    expect(find.textContaining('5 days'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(
      await stored(),
      Coverage(
        CalendarDay(2026, 12, 14),
        CalendarDay(2026, 12, 18),
        CoverageUnit.days,
      ),
    );

    await edit();
    await tester.tap(find.byKey(const Key('coverage')));
    await settle(tester);
    await tester.tap(find.text('Remove Coverage'));
    await settle(tester);
    expect(find.text('Just the Paid Date'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(await stored(), isNull);
  });
}
