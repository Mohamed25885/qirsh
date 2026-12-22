import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/widgets/widgets.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/features/budgets/budgets_providers.dart';
import 'package:qirsh/features/entries/entries_providers.dart';
import 'package:qirsh/features/entries/tag_sheet.dart';
import 'package:qirsh/features/entries/entries_screen.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

Money egp(int minor) => Money(minor, 'EGP');

void main() {
  late ProviderContainer c;
  late String bank, petsId, work;

  /// Seeds a month of Entries on the fake clock's day, 12 Dec 2026.
  Future<void> seed(WidgetTester tester) async {
    c = makeContainer(rates: FakeRateSource()..rates['USD>EGP'] = '50');
    await tester.runAsync(() async {
      await c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP');
      final accounts = c.read(accountsRepositoryProvider);
      bank = await accounts.createBankAccount(name: 'CIB', currency: 'EGP');
      final categories = await latest(c, categoriesProvider.future);
      petsId = await c.read(categoriesRepositoryProvider).add('Pets');
      work = await c.read(tagsRepositoryProvider).add('work');
      final repo = c.read(entriesRepositoryProvider);
      final wallet = AccountsRepository.cashWalletId('EGP');
      await repo.logExpense(
        title: 'Lunch',
        accountId: wallet,
        amount: egp(8500),
        categoryId: categories.first.id,
        paidDate: CalendarDay(2026, 12, 12),
      );
      await repo.logExpense(
        title: 'Dog walk',
        accountId: bank,
        amount: egp(25000),
        categoryId: petsId,
        paidDate: CalendarDay(2026, 12, 12),
        tagIds: {work},
      );
      await repo.logIncome(
        title: 'Income',
        accountId: bank,
        amount: egp(1000000),
        paidDate: CalendarDay(2026, 12, 11),
      );
      await repo.logExpense(
        title: 'Bus',
        accountId: wallet,
        amount: egp(4000),
        categoryId: categories.firstWhere((x) => x.builtIn == 'transport').id,
        paidDate: CalendarDay(2026, 12, 3),
      );
    });
  }

  Future<void> open(
    WidgetTester tester, {
    String locale = 'en',
    double scale = 1,
  }) async {
    await pumpQirsh(
      tester,
      c,
      textScale: scale,
      phoneStorage: {'locale': locale},
    );
    await tester.tap(find.byTooltip(locale == 'en' ? 'Entries' : 'القيود'));
    await settle(tester);
  }

  Future<void> pick(WidgetTester tester, String chip, String option) async {
    await tester.ensureVisible(find.byKey(Key('filter.$chip')));
    await tester.tap(find.byKey(Key('filter.$chip')));
    await settle(tester);
    // The sheet scrolls, and a small phone shows only the first few options.
    final choice = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.text(option),
    );
    await tester.dragUntilVisible(
      choice,
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(ListView),
      ),
      const Offset(0, -100),
    );
    // It may sit at the sheet's very edge.
    await tester.ensureVisible(choice);
    await tester.pumpAndSettle();
    await tester.tap(choice);
    await settle(tester);
  }

  testWidgets('Entries are grouped by day, newest first, with day totals', (
    tester,
  ) async {
    await seed(tester);
    await open(tester);
    expect(find.byType(EntriesScreen), findsOneWidget);
    final headers = find.byType(DayGroupHeader);
    expect(find.text('Today'), findsOneWidget);
    // Today's total is what was spent that day: 85.00 + 250.00.
    expect(
      find.descendant(
        of: headers.first,
        matching: find.textContaining('EGP 335.00', findRichText: true),
      ),
      findsOneWidget,
    );
    expect(find.text('Lunch'), findsOneWidget);
    await tester.dragUntilVisible(
      find.text('Yesterday'),
      find.byType(CustomScrollView),
      const Offset(0, -100),
    );
    // An older day is headed by its date.
    await tester.dragUntilVisible(
      find.text('Thu, Dec 3'),
      find.byType(CustomScrollView),
      const Offset(0, -200),
    );
    expect(find.text('Bus'), findsOneWidget);
    await tester.dragUntilVisible(
      find.text('Today'),
      find.byType(CustomScrollView),
      const Offset(0, 200),
    );
    // A Category the user added shows by name, and Tags show beside it.
    expect(find.text('Dog walk'), findsOneWidget);
    // Income is shown with a plus, not a sign on money out.
    expect(
      find.textContaining('+EGP 10,000.00', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('In, Out and Net are shown over the three views', (tester) async {
    await seed(tester);
    await open(tester);
    expect(find.text('In'), findsOneWidget);
    expect(find.text('Out'), findsOneWidget);
    expect(find.text('Net'), findsOneWidget);
    expect(
      find.textContaining('EGP 9,625.00', findRichText: true),
      findsWidgets,
    );
    expect(find.text('Daily'), findsOneWidget);
    expect(find.text('Calendar'), findsOneWidget);
    expect(find.text('Monthly'), findsOneWidget);
  });

  Finder amount(String text) => find.textContaining(text, findRichText: true);

  Future<void> view(WidgetTester tester, String name) async {
    await tester.tap(find.text(name));
    await settle(tester);
  }

  /// The month before the seed's: one Expense of EGP 1,250, on 20 Nov.
  Future<void> seedNovember(WidgetTester tester) => tester.runAsync(() async {
    await c
        .read(entriesRepositoryProvider)
        .logExpense(
          title: 'Winter coat',
          accountId: bank,
          amount: egp(125000),
          categoryId: petsId,
          paidDate: CalendarDay(2026, 11, 20),
        );
  });

  Future<void> tapOn(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await settle(tester);
  }

  Finder day(int d, [int month = 12]) =>
      find.byKey(Key('day.${CalendarDay(2026, month, d)}'));
  Finder inDay(int d, String text, [int month = 12]) =>
      find.descendant(of: day(d, month), matching: find.text(text));

  testWidgets('a Net below zero says so under its amount (#129)', (
    tester,
  ) async {
    await seed(tester);
    await tester.runAsync(
      () async => c
          .read(entriesRepositoryProvider)
          .logExpense(
            title: 'Laptop',
            accountId: bank,
            amount: egp(2000000),
            categoryId: petsId,
            paidDate: CalendarDay(2026, 12, 12),
          ),
    );
    await open(tester);
    final amount = find.text(
      '\u2066EGP 10,375.00\u2069',
      findRichText: true,
    );
    expect(
      tester.getTopLeft(find.text('below zero')).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(amount).dy),
    );
  });

  testWidgets('Calendar shows a month from Saturday, with what each day '
      'cost, and In, Out and Net of that month', (tester) async {
    await seed(tester);
    await seedNovember(tester);
    await open(tester);
    await view(tester, 'Calendar');
    expect(find.text('December'), findsOneWidget);
    expect(inDay(12, '335'), findsOneWidget);
    expect(inDay(3, '40'), findsOneWidget);
    // Income is not spending: the 11th shows only its number.
    expect(inDay(11, ''), findsOneWidget);
    // 1 December 2026 is a Tuesday: the fourth column from Saturday.
    expect(
      tester.getCenter(day(1)).dx,
      closeTo(tester.getCenter(find.text('Tue')).dx, 1),
    );
    expect(tester.getCenter(find.text('Sat')).dx, tester.getCenter(day(5)).dx);
    // November's coat is not in December's figures.
    expect(amount('EGP 9,625.00'), findsWidgets);
    // The days are read out in full.
    expect(
      find.bySemanticsLabel(RegExp('Sat, Dec 12.*Money out.*EGP 335')),
      findsOneWidget,
    );
  });

  testWidgets('a day narrows the list to its Entries, and again brings the '
      'month back', (tester) async {
    await seed(tester);
    await open(tester);
    await view(tester, 'Calendar');
    await tapOn(tester, day(12));
    await tester.scrollUntilVisible(
      find.text('Dog walk'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byType(DayGroupHeader), findsOneWidget);
    await tester.scrollUntilVisible(
      day(12),
      -150,
      scrollable: find.byType(Scrollable).first,
    );
    // A day with nothing on it says so.
    await tapOn(tester, day(7));
    await tester.scrollUntilVisible(
      find.text('No Entries here'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.scrollUntilVisible(
      day(7),
      -150,
      scrollable: find.byType(Scrollable).first,
    );
    await tapOn(tester, day(7));
    await tester.scrollUntilVisible(
      find.text('Bus'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('the Calendar moves between the months that hold Entries', (
    tester,
  ) async {
    await seed(tester);
    await seedNovember(tester);
    await open(tester);
    await view(tester, 'Calendar');
    IconButton button(String id) =>
        tester.widget(find.byKey(Key('entriesMonth.$id')));
    expect(button('next').onPressed, isNull);
    await tapOn(tester, day(12));
    await tester.scrollUntilVisible(
      find.byKey(const Key('entriesMonth.back')),
      -150,
      scrollable: find.byType(Scrollable).first,
    );
    await tapOn(tester, find.byKey(const Key('entriesMonth.back')));
    expect(find.text('November'), findsOneWidget);
    expect(inDay(20, '1.3k', 11), findsOneWidget);
    expect(button('back').onPressed, isNull);
    // The day picked in December doesn't empty November.
    await tester.scrollUntilVisible(
      find.text('Winter coat'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
  });

  testWidgets('Monthly lists each month, newest first, and opens it', (
    tester,
  ) async {
    await seed(tester);
    await seedNovember(tester);
    await open(tester);
    await view(tester, 'Monthly');
    expect(find.byType(DayGroupHeader), findsNothing);
    expect(
      tester.getTopLeft(find.text('December')).dy,
      lessThan(tester.getTopLeft(find.text('November')).dy),
    );
    Finder inMonth(int m, String text) => find.descendant(
      of: find.byKey(Key('month.${CalendarDay(2026, m, 1)}')),
      matching: amount(text),
    );
    expect(inMonth(12, 'EGP 10,000.00'), findsOneWidget);
    expect(inMonth(12, 'EGP 375.00'), findsOneWidget);
    expect(inMonth(11, 'EGP 1,250.00'), findsOneWidget);
    // Filters apply here too: only the coat and the dog walk are Pets.
    await pick(tester, 'category', 'Pets');
    expect(inMonth(12, 'EGP 250.00'), findsOneWidget);
    await tester.tap(find.text('November'));
    await settle(tester);
    expect(inDay(20, '1.3k', 11), findsOneWidget);
    // Kept while moving between tabs.
    await tester.tap(find.byTooltip('Reports'));
    await settle(tester);
    await tester.tap(find.byTooltip('Entries'));
    await settle(tester);
    expect(inDay(20, '1.3k', 11), findsOneWidget);
  });

  testWidgets('an old month opens at the top of its Calendar', (tester) async {
    await seed(tester);
    await tester.runAsync(() async {
      for (var back = 1; back <= 14; back++) {
        final m = DateTime(2026, 12 - back);
        await c
            .read(entriesRepositoryProvider)
            .logExpense(
              title: 'Rent',
              accountId: bank,
              amount: egp(1000),
              categoryId: petsId,
              paidDate: CalendarDay(m.year, m.month, 5),
            );
      }
    });
    await open(tester);
    await view(tester, 'Monthly');
    final oldest = find.text('October 2025');
    await tester.scrollUntilVisible(
      oldest,
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tapOn(tester, oldest);
    expect(find.byKey(const Key('entriesMonth')).hitTestable(), findsOneWidget);
    expect(find.text('October 2025'), findsOneWidget);
  });

  testWidgets('this month in the Calendar stays this month when it changes', (
    tester,
  ) async {
    await seed(tester);
    await seedNovember(tester);
    final query = c.read(entriesQueryProvider.notifier);
    query.openMonth(CalendarDay(2026, 11, 1));
    expect(c.read(entriesQueryProvider).month, CalendarDay(2026, 11, 1));
    query.openMonth(CalendarDay(2026, 12, 1));
    query.toggleDay(CalendarDay(2026, 12, 3));
    query.toggleDay(CalendarDay(2026, 12, 3));
    expect(c.read(entriesQueryProvider).month, isNull);
    expect(c.read(entriesQueryProvider).day, isNull);
  });

  test('past midnight, the next month opens before the app knows the date', () {
    final clock = FakeClock()..now = DateTime(2026, 12, 31, 23);
    final c = makeContainer(clock: clock);
    expect(c.read(currentMonthDayProvider), CalendarDay(2026, 12, 31));
    clock.now = DateTime(2027, 1, 1);
    c.read(entriesQueryProvider.notifier).openMonth(CalendarDay(2027, 1, 1));
    expect(c.read(entriesQueryProvider).month, CalendarDay(2027, 1, 1));
  });

  testWidgets('the search text is still in its box after another tab', (
    tester,
  ) async {
    await seed(tester);
    await open(tester);
    await tester.enterText(find.byKey(const Key('search')), 'pets');
    await settle(tester);
    await tester.tap(find.byTooltip('Reports'));
    await settle(tester);
    await tester.tap(find.byTooltip('Entries'));
    await settle(tester);
    expect(find.text('pets'), findsOneWidget);
    expect(find.text('Lunch'), findsNothing);
  });

  testWidgets('Calendar and Monthly fit a small phone in Arabic at 1.3, '
      'mirrored', (tester) async {
    await seed(tester);
    await seedNovember(tester);
    tester.view.physicalSize =
        const Size(320, 640) * tester.view.devicePixelRatio;
    addTearDown(tester.view.reset);
    await open(tester, locale: 'ar', scale: 1.3);
    await view(tester, 'تقويم');
    expect(
      tester.getCenter(day(5)).dx,
      greaterThan(tester.getCenter(day(6)).dx),
    );
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      find.text('شهري'),
      -150,
      scrollable: find.byType(Scrollable).first,
    );
    await view(tester, 'شهري');
    expect(find.text('ديسمبر'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('search narrows by Category, Tag and Account names', (
    tester,
  ) async {
    await seed(tester);
    await open(tester);
    await tester.enterText(find.byKey(const Key('search')), 'pets');
    await settle(tester);
    expect(find.text('Dog walk'), findsOneWidget);
    expect(find.text('Lunch'), findsNothing);
    await tester.enterText(find.byKey(const Key('search')), 'WORK');
    await settle(tester);
    expect(find.text('Dog walk'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('search')), 'transport');
    await settle(tester);
    expect(find.text('Bus'), findsOneWidget);
    expect(find.text('Dog walk'), findsNothing);
    await tester.enterText(find.byKey(const Key('search')), 'zzz');
    await settle(tester);
    expect(find.text('No Entries match'), findsOneWidget);
  });

  testWidgets('each filter narrows the list, and All clears it', (
    tester,
  ) async {
    await seed(tester);
    await open(tester);
    await pick(tester, 'category', 'Pets');
    expect(find.text('Dog walk'), findsOneWidget);
    expect(find.text('Lunch'), findsNothing);
    await pick(tester, 'category', 'All categories');
    expect(find.text('Lunch'), findsOneWidget);

    await pick(tester, 'tag', 'work');
    expect(find.text('Dog walk'), findsOneWidget);
    expect(find.text('Lunch'), findsNothing);
    await pick(tester, 'tag', 'All tags');

    await pick(tester, 'account', 'CIB');
    expect(find.text('Dog walk'), findsOneWidget);
    expect(find.text('Income'), findsOneWidget);
    expect(find.text('Lunch'), findsNothing);
    await pick(tester, 'account', 'All accounts');

    await pick(tester, 'type', 'Income');
    expect(find.text('Income'), findsNWidgets(2)); // the chip and the row
    expect(find.text('Lunch'), findsNothing);
  });

  testWidgets('editing an Entry changes the list and keeps its day', (
    tester,
  ) async {
    await seed(tester);
    await open(tester);
    await tester.tap(find.text('Lunch'));
    await settle(tester);
    expect(find.text('Edit Entry'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('amount')), '99.50');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('Edit Entry'), findsNothing);
    expect(
      find.textContaining('EGP 99.50', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('Today'), findsOneWidget);
  });

  testWidgets('an Entry can be given a user Category and Tags when edited', (
    tester,
  ) async {
    await seed(tester);
    await open(tester);
    await tester.tap(find.text('Lunch'));
    await settle(tester);
    await tester.ensureVisible(find.text('Pets'));
    await tester.tap(find.text('Pets'));
    await tester.ensureVisible(find.byKey(const Key('addTag')));
    await tester.tap(find.byKey(const Key('addTag')));
    await settle(tester);
    await tester.tap(
      find.descendant(of: find.byType(TagSheet), matching: find.text('work')),
    );
    await tester.tap(find.text('Done'));
    await settle(tester);
    await tester.tap(find.text('Save'));
    await settle(tester);
    // The Title is what the row shows; the Category and Tag changed under it.
    final food = (await tester.runAsync(
      () => latest(c, entryItemsProvider.future),
    ))!.firstWhere((e) => e.title == 'Lunch');
    expect(food.categoryId, petsId);
    expect(food.tagIds, {work});
  });

  testWidgets('deleting offers Undo, and Undo brings the Entry back', (
    tester,
  ) async {
    await seed(tester);
    await open(tester);
    await tester.tap(find.text('Lunch'));
    await settle(tester);
    await tester.tap(find.byTooltip('Delete'));
    await settle(tester);
    expect(find.text('Lunch'), findsNothing);
    expect(find.textContaining('Entry deleted'), findsWidgets);
    await tester.tap(find.text('Undo').first);
    await settle(tester);
    expect(find.text('Lunch'), findsOneWidget);
  });

  testWidgets('swiping a row toward the start deletes it, and Undo restores', (
    tester,
  ) async {
    await seed(tester);
    await open(tester);
    await tester.drag(find.text('Lunch'), const Offset(-300, 0));
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
    expect(find.text('Lunch'), findsNothing);
    expect(find.textContaining('Entry deleted'), findsWidgets);
    await tester.tap(find.text('Undo').first);
    await settle(tester);
    expect(find.text('Lunch'), findsOneWidget);
  });

  testWidgets('a deleted Entry is under Recently deleted until restored', (
    tester,
  ) async {
    await seed(tester);
    await open(tester);
    await tester.tap(find.text('Lunch'));
    await settle(tester);
    await tester.tap(find.byTooltip('Delete'));
    await settle(tester);
    await tester.tap(find.byTooltip('Recently deleted'));
    await settle(tester);
    expect(find.text('Lunch'), findsOneWidget);
    await tester.tap(find.text('Restore'));
    await settle(tester);
    expect(find.text('Nothing deleted in the last 30 days'), findsOneWidget);
    await tester.pageBack();
    await settle(tester);
    expect(find.text('Lunch'), findsOneWidget);
  });

  testWidgets('Restore explains why an Entry of a deleted Account stays', (
    tester,
  ) async {
    await seed(tester);
    await tester.runAsync(() async {
      final repo = c.read(entriesRepositoryProvider);
      final id = await repo.logExpense(
        title: 'Test',
        accountId: await c
            .read(accountsRepositoryProvider)
            .createBankAccount(name: 'Old', currency: 'EGP'),
        amount: egp(100),
        categoryId: petsId,
        paidDate: CalendarDay(2026, 12, 12),
      );
      await repo.delete(id);
      final accounts = await latest(c, balancesProvider.future);
      await c
          .read(accountsRepositoryProvider)
          .delete(
            accounts.firstWhere((b) => b.account.name == 'Old').account.id,
          );
    });
    await open(tester);
    await tester.tap(find.byTooltip('Recently deleted'));
    await settle(tester);
    await tester.tap(find.text('Restore'));
    await settle(tester);
    expect(find.textContaining("Can't restore"), findsOneWidget);
  });

  testWidgets('with no Default Currency yet nothing assumes one', (
    tester,
  ) async {
    c = makeContainer();
    await pumpQirsh(tester, c);
    final navigator = Navigator.of(tester.element(find.byType(Scaffold).first));
    unawaited(
      navigator.push(
        MaterialPageRoute<void>(builder: (_) => const EntriesScreen()),
      ),
    );
    await settle(tester);
    expect(find.byType(EntriesScreen), findsOneWidget);
    expect(find.textContaining('EGP'), findsNothing);
  });

  testWidgets('totals use the Default Currency from the settings', (
    tester,
  ) async {
    c = makeContainer(rates: FakeRateSource()..rates['EGP>USD'] = '0.02');
    await tester.runAsync(() async {
      await c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'USD');
      final categories = await latest(c, categoriesProvider.future);
      await c
          .read(entriesRepositoryProvider)
          .logExpense(
            title: 'Test',
            accountId:
                (await c.read(accountsRepositoryProvider).cashWallet('USD')).id,
            amount: Money(500, 'USD'),
            categoryId: categories.first.id,
            paidDate: CalendarDay(2026, 12, 12),
          );
    });
    await open(tester);
    expect(find.textContaining('USD'), findsWidgets);
    expect(find.textContaining('EGP'), findsNothing);
  });

  testWidgets('an Exchange says only its date and Tags can change', (
    tester,
  ) async {
    await seed(tester);
    await tester.runAsync(() async {
      final accounts = c.read(accountsRepositoryProvider);
      await c
          .read(entriesRepositoryProvider)
          .logExchange(
            title: 'Exchange',
            feeTitle: 'Fee',
            fromAccountId: bank,
            toAccountId: (await accounts.cashWallet('USD')).id,
            sent: egp(5000),
            received: Money(100, 'USD'),
            paidDate: CalendarDay(2026, 12, 12),
          );
    });
    await open(tester);
    await tester.tap(find.text('Exchange').first);
    await settle(tester);
    expect(find.textContaining('delete it and add it again'), findsOneWidget);
  });

  testWidgets('an empty list says so', (tester) async {
    c = makeContainer();
    await tester.runAsync(
      () => c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP'),
    );
    await open(tester);
    expect(find.text('No Entries yet'), findsOneWidget);
  });

  for (final scale in [1.0, 1.3]) {
    testWidgets('Entries, Edit and Recently deleted fit in Arabic at $scale', (
      tester,
    ) async {
      await seed(tester);
      await open(tester, locale: 'ar', scale: scale);
      expectRtl(tester, EntriesScreen);
      expect(find.text('اليوم'), findsOneWidget);
      await tester.tap(find.text('Dog walk'));
      await settle(tester);
      expect(find.text('تعديل القيد'), findsOneWidget);
      await tester.tap(find.byTooltip('حذف'));
      await settle(tester);
      await tester.tap(find.byTooltip('المحذوفة مؤخرًا'));
      await settle(tester);
      expect(find.text('استعادة'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final locale in ['en', 'ar']) {
    testWidgets(
      'a foreign Entry shows both amounts; editing keeps its rate ($locale)',
      (tester) async {
        c = makeContainer(rates: FakeRateSource()..rates['USD>EGP'] = '50');
        late String id;
        await tester.runAsync(() async {
          await c
              .read(settingsRepositoryProvider)
              .completeOnboarding(defaultCurrency: 'EGP');
          final usd =
              (await c.read(accountsRepositoryProvider).cashWallet('USD')).id;
          final food = (await latest(c, categoriesProvider.future)).first.id;
          id = await c
              .read(entriesRepositoryProvider)
              .logExpense(
                title: 'Test',
                accountId: usd,
                amount: Money(1000, 'USD'),
                categoryId: food,
                paidDate: CalendarDay(2026, 12, 12),
              );
        });
        await open(tester, locale: locale, scale: 1.3);
        expect(
          find.textContaining('EGP 500.00', findRichText: true),
          findsWidgets,
        );
        expect(
          find.textContaining('USD 10.00', findRichText: true),
          findsOneWidget,
        );
        // Scrolled clear of the floating bar, as a user would on this phone.
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -120));
        await settle(tester);
        expect(
          find.textContaining('USD 10.00', findRichText: true).hitTestable(),
          findsOneWidget,
        );
        await tester.tap(find.textContaining('USD 10.00', findRichText: true));
        await settle(tester);
        expect(find.textContaining('1 USD = 50 EGP'), findsOneWidget);
        await tester.enterText(find.byKey(const Key('amount')), '20');
        await tester.tap(find.byType(FilledButton));
        await settle(tester);
        final stored = await tester.runAsync(
          () => latest(c, entryItemsProvider.future),
        );
        expect(stored!.single.id, id);
        expect(stored.single.amount, Money(2000, 'USD'));
        expect(stored.single.dayRate!.rate.toString(), '50');
        expect(
          find.textContaining('EGP 1,000.00', findRichText: true),
          findsWidgets,
        );
      },
    );
  }

  testWidgets('a row shows its Category and Tags under the Title', (
    tester,
  ) async {
    await seed(tester);
    await tester.runAsync(
      () => c
          .read(entriesRepositoryProvider)
          .logExpense(
            title: 'Birthday cake',
            accountId: bank,
            amount: egp(30000),
            categoryId: petsId,
            paidDate: CalendarDay(2026, 12, 12),
            tagIds: {work},
          ),
    );
    await open(tester, scale: 1.3);
    final row = find.widgetWithText(EntryRow, 'Birthday cake');
    final line = find.descendant(
      of: row,
      matching: find.text('Pets \u00b7 work'),
    );
    expect(line, findsOneWidget);
    // One muted line, cut short with an ellipsis rather than growing.
    final text = tester.widget<Text>(line);
    expect(text.maxLines, 1);
    expect(text.overflow, TextOverflow.ellipsis);
    expect(tester.takeException(), isNull);
  });
}
