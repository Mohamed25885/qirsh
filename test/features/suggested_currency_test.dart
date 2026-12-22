import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/widgets/account_field_row.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/data/tables.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry_item.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/rate.dart';
import 'package:qirsh/features/entries/add_entry_screen.dart';
import 'package:qirsh/features/entries/entries_providers.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

/// New Entries start in the currency of where the user is (#21, ADR 0012).
void main() {
  Future<ProviderContainer> start(
    WidgetTester tester, {
    String? network,
    bool on = true,
    bool trip = false,
    bool arabic = false,
  }) async {
    final c = makeContainer(
      clock: FakeClock()..now = DateTime(2026, 12, 13, 12),
      location: FakeLocationSource('Africa/Cairo', network),
      rates: FakeRateSource()
        ..rates['VND>EGP'] = '0.002'
        ..rates['USD>EGP'] = '50',
    );
    await tester.runAsync(() async {
      final settings = c.read(settingsRepositoryProvider);
      await settings.completeOnboarding(defaultCurrency: 'EGP');
      if (!on) await settings.setLocationBasedCurrency(false);
      await c
          .read(accountsRepositoryProvider)
          .createCreditCard(
            name: 'Visa',
            terms: CreditCardTerms(
              limit: Money(5000000, 'EGP'),
              statementDay: 5,
              dueDay: 20,
              last4: '4521',
            ),
          );
      if (trip) {
        await c
            .read(tripsRepositoryProvider)
            .save(
              name: 'Vietnam',
              start: CalendarDay(2026, 12, 10),
              end: CalendarDay(2026, 12, 20),
              budget: Money(150000, 'USD'),
              currencies: const ['VND', 'USD'],
            );
        await c
            .read(entriesRepositoryProvider)
            .logExpense(
              title: 'Pho',
              accountId: (await c
                  .read(accountsRepositoryProvider)
                  .createCashWallet(currency: 'VND')),
              amount: Money(60000, 'VND'),
              categoryId: stableId('category/food'),
              paidDate: CalendarDay(2026, 12, 12),
            );
      }
    });
    if (arabic) {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }
    await pumpQirsh(
      tester,
      c,
      textScale: arabic ? 1.3 : 1,
      phoneStorage: {'locale': arabic ? 'ar' : 'en'},
    );
    return c;
  }

  Future<List<EntryItem>> entries(WidgetTester tester, ProviderContainer c) =>
      tester
          .runAsync(() => latest(c, entryItemsProvider.future))
          .then((v) => v!);

  Finder pill(String currency) => find.descendant(
    of: find.byKey(const Key('currencyPill')),
    matching: find.textContaining(currency),
  );

  Future<void> quick(WidgetTester tester, String line) async {
    await tester.enterText(find.byType(TextField).first, line);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle(tester);
  }

  testWidgets('the form starts in the currency of where the phone is', (
    tester,
  ) async {
    final c = await start(tester, network: 'VN');
    await openAddExpense(tester);
    expect(pill('VND'), findsOneWidget);
    expect(find.text('VND · here'), findsOneWidget);
    expect(find.textContaining("you're in Vietnam"), findsOneWidget);
    await tester.enterText(find.byKey(const Key('amount')), '60000');
    await tester.enterText(find.byKey(const Key('title')), 'Pho');
    await tester.tap(find.textContaining('Save').last);
    await settle(tester);
    expect((await entries(tester, c)).single.amount, Money(60000, 'VND'));
  });

  testWidgets('home is one tap away', (tester) async {
    await start(tester, network: 'VN');
    await openAddExpense(tester);
    await tester.tap(find.byKey(const Key('away.EGP')));
    await settle(tester);
    expect(pill('EGP'), findsOneWidget);
  });

  testWidgets('a quick entry is in it, on a card it names too, but not '
      'over a currency that was typed', (tester) async {
    await start(tester, network: 'VN');
    for (final (line, shown) in [
      ('60000 pho', 'VND'),
      ('60000 pho visa', 'VND'),
      ('5 usd pho', 'USD'),
    ]) {
      await quick(tester, line);
      expect(
        find.textContaining(shown, findRichText: true),
        findsWidgets,
        reason: line,
      );
      if (shown == 'USD') {
        expect(find.textContaining('VND', findRichText: true), findsNothing);
      }
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await settle(tester);
    }
  });

  testWidgets('switched off, or nowhere found, the Trip\'s last currency is '
      'used', (tester) async {
    await start(tester, network: 'US', on: false, trip: true);
    await openAddExpense(tester);
    expect(pill('VND'), findsOneWidget);
    expect(find.textContaining('· here'), findsNothing);
    expect(find.byKey(const Key('away.USD')), findsOneWidget);
  });
  testWidgets('nowhere found: the Trip\'s too', (tester) async {
    await start(tester, trip: true);
    await openAddExpense(tester);
    expect(pill('VND'), findsOneWidget);
  });

  testWidgets('at home, or off with no Trip, nothing changes', (tester) async {
    await start(tester, network: 'VN', on: false);
    await openAddExpense(tester);
    expect(pill('EGP'), findsOneWidget);
    expect(find.byKey(const Key('away.EGP')), findsNothing);
  });

  testWidgets('it fits a small phone in Arabic', (tester) async {
    await start(tester, network: 'VN', trip: true, arabic: true);
    await tester.tap(find.byKey(const Key('quickEntryAdd')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('addMenu.expense')));
    await settle(tester);
    expect(find.byType(AddEntryScreen), findsOneWidget);
    expect(find.text('VND · هنا'), findsOneWidget);
    expect(find.textContaining('فيتنام'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a quick entry of 60000 is 60,000, not 60 million', (
    tester,
  ) async {
    await start(tester, network: 'VN');
    await quick(tester, '60000 pho');
    expect(find.textContaining('60.000.000', findRichText: true), findsNothing);
    expect(find.textContaining('60.000', findRichText: true), findsWidgets);
  });

  testWidgets('a foreign fee is not the Trip\'s last currency', (tester) async {
    final c = await start(tester, on: false, trip: true);
    await tester.runAsync(() async {
      final visa = (await latest(
        c,
        balancesProvider.future,
      )).firstWhere((b) => b.account.name == 'Visa').account;
      await c
          .read(entriesRepositoryProvider)
          .logExpense(
            title: 'Grab',
            accountId: visa.id,
            amount: Money(60000, 'VND'),
            conversion: DayRate(
              Rate.tryParse('0.002')!,
              'EGP',
              RateKind.manual,
            ),
            fee: Money(500, 'EGP'),
            categoryId: stableId('category/food'),
            paidDate: CalendarDay(2026, 12, 13),
          );
    });
    await settle(tester);
    await openAddExpense(tester);
    expect(pill('VND'), findsOneWidget);
  });

  testWidgets('picking a Cash Wallet pays in its own currency', (tester) async {
    await start(tester, network: 'VN');
    await openAddExpense(tester);
    expect(pill('VND'), findsOneWidget);
    await tester.ensureVisible(find.byType(AccountFieldRow).first);
    await settle(tester);
    await tester.tap(find.byType(AccountFieldRow).first);
    await settle(tester);
    await tester.tap(
      find.byKey(Key('account.${AccountsRepository.cashWalletId('EGP')}')),
    );
    await settle(tester);
    expect(pill('EGP'), findsOneWidget);
  });

  testWidgets('only an Expense starts in it', (tester) async {
    await start(tester, network: 'VN');
    await openAddExpense(tester);
    await tester.tap(find.byKey(const Key('kind.income')));
    await settle(tester);
    expect(pill('EGP'), findsOneWidget);
    await tester.tap(find.byKey(const Key('kind.expense')));
    await settle(tester);
    expect(pill('VND'), findsOneWidget);
  });
}
