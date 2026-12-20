import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/widgets/account_sheet.dart';
import 'package:qirsh/core/widgets/currency_sheet.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/database.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/rate.dart';
import 'package:qirsh/features/entries/add_entry_screen.dart';
import 'package:qirsh/features/home/home_screen.dart';
import 'package:qirsh/features/entries/entries_providers.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

Money egp(int minor) => Money(minor, 'EGP');
Money usd(int minor) => Money(minor, 'USD');

void main() {
  late FakeRateSource source;
  late ProviderContainer c;

  Future<void> onboard(WidgetTester tester) => tester.runAsync(
    () => c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP'),
  );

  Future<List<Entry>> entries(WidgetTester tester) => tester
      .runAsync(
        () => c
            .read(databaseProvider)
            .select(c.read(databaseProvider).entries)
            .get(),
      )
      .then((v) => v!);

  Future<void> openAdd(
    WidgetTester tester, {
    String tooltip = 'Log Expense',
  }) async {
    await tester.tap(find.byTooltip(tooltip));
    await settle(tester);
  }

  Future<void> pickCurrency(WidgetTester tester, Key pill, String code) async {
    await tester.tap(find.byKey(pill));
    await settle(tester);
    await tester.enterText(
      find.descendant(
        of: find.byType(CurrencySheet),
        matching: find.byType(TextField),
      ),
      code,
    );
    await settle(tester);
    await tester.tap(find.byKey(Key('currency.$code')));
    await settle(tester);
  }

  /// Taps something that may be below the fold or in a scrolled row.
  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        finder,
        120,
        scrollable: find.byType(Scrollable).first,
      );
    }
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await settle(tester);
  }

  /// Opens the From Account field's sheet and picks [name].
  Future<void> pickFromAccount(WidgetTester tester, String name) async {
    final field = find.descendant(
      of: find.byKey(const Key('fromAccountField')),
      matching: find.byType(InkWell),
    );
    await tapVisible(tester, field);
    await tester.tap(
      find.descendant(
        of: find.byType(AccountSheet),
        matching: find.text(name),
      ),
    );
    await settle(tester);
  }

  setUp(() {
    source = FakeRateSource()
      ..rates['USD>EGP'] = '54.2'
      ..rates['EGP>USD'] = '0.0185';
    c = makeContainer(rates: source);
  });

  testWidgets('a new currency gets a Cash Wallet and shows its Day\'s Rate', (
    tester,
  ) async {
    await onboard(tester);
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    await openAdd(tester);
    await pickCurrency(tester, const Key('currencyPill'), 'USD');

    expect(find.textContaining('1 USD = 54.2 EGP'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('amount')), '10');
    await tester.enterText(find.byKey(const Key('title')), 'Test');
    await settle(tester);
    // What 10.00 USD comes to.
    expect(find.textContaining('542.00'), findsOneWidget);

    await tester.tap(find.text('Save'));
    await settle(tester);

    final saved = (await entries(tester)).single;
    expect(saved.dayRate, '54.2');
    expect(saved.dayRateKind, RateKind.fetched);
    final balances = await tester.runAsync(
      () => latest(c, balancesProvider.future),
    );
    expect(
      balances!.firstWhere((b) => b.account.currency == 'USD').balance,
      usd(-1000),
    );
  });

  testWidgets('picking a currency and backing out leaves no wallet', (
    tester,
  ) async {
    await onboard(tester);
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    await openAdd(tester);
    await pickCurrency(tester, const Key('currencyPill'), 'USD');
    await tester.enterText(find.byKey(const Key('amount')), '10');
    await tester.enterText(find.byKey(const Key('title')), 'Test');
    await tester.pageBack();
    await settle(tester);
    expect(find.byType(AddEntryScreen), findsNothing);
    final balances = (await tester.runAsync(
      () => latest(c, balancesProvider.future),
    ))!;
    expect(balances.where((b) => b.account.currency == 'USD'), isEmpty);
    expect(await entries(tester), isEmpty);
  });

  testWidgets('typing a rate overrides the Day\'s Rate', (tester) async {
    await onboard(tester);
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    await openAdd(tester);
    await pickCurrency(tester, const Key('currencyPill'), 'USD');
    await tester.enterText(find.byKey(const Key('amount')), '10');
    await tester.enterText(find.byKey(const Key('title')), 'Test');

    await tapVisible(tester, find.byKey(const Key('dayRate')));
    await tester.enterText(find.byKey(const Key('rateField')), '50');
    await tester.tap(find.text('OK'));
    await settle(tester);
    expect(find.textContaining('1 USD = 50 EGP'), findsOneWidget);
    expect(find.text('Typed by you'), findsOneWidget);

    await tester.tap(find.text('Save'));
    await settle(tester);
    final saved = (await entries(tester)).single;
    expect(saved.dayRate, '50');
    expect(saved.dayRateKind, RateKind.manual);
  });

  testWidgets('offline, the cached rate is used and marked stale', (
    tester,
  ) async {
    await onboard(tester);
    await tester.runAsync(
      () => c
          .read(ratesRepositoryProvider)
          .rate('USD', 'EGP', CalendarDay(2026, 12, 1)),
    );
    source.offline = true;
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    await openAdd(tester);
    await pickCurrency(tester, const Key('currencyPill'), 'USD');
    expect(find.textContaining('1 USD = 54.2 EGP'), findsOneWidget);
    expect(find.text('Older rate, no network'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('amount')), '10');
    await tester.enterText(find.byKey(const Key('title')), 'Test');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect((await entries(tester)).single.dayRateKind, RateKind.stale);
  });

  testWidgets('offline with no rate, Save waits for a typed one', (
    tester,
  ) async {
    await onboard(tester);
    source.offline = true;
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    await openAdd(tester);
    await pickCurrency(tester, const Key('currencyPill'), 'USD');
    expect(find.text('No rate yet. Tap to type one.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('amount')), '10');
    await tester.enterText(find.byKey(const Key('title')), 'Test');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('Type a rate to save'), findsOneWidget);
    expect(await entries(tester), isEmpty);

    await tapVisible(tester, find.byKey(const Key('dayRate')));
    await tester.enterText(find.byKey(const Key('rateField')), '48.5');
    await tester.tap(find.text('OK'));
    await settle(tester);
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect((await entries(tester)).single.dayRate, '48.5');
  });

  testWidgets('an Exchange shows its implied rate and saves its Fee', (
    tester,
  ) async {
    await onboard(tester);
    await tester.runAsync(() async {
      final id = await c
          .read(accountsRepositoryProvider)
          .createBankAccount(name: 'Travel', currency: 'USD');
      await c
          .read(entriesRepositoryProvider)
          .logIncome(
            title: 'Test',
            accountId: id,
            amount: usd(50000),
            paidDate: CalendarDay.of(DateTime.now()),
            dayRate: DayRate(Rate.tryParse('54')!, 'EGP', RateKind.manual),
          );
    });
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    await openAdd(tester);
    // The types scroll sideways on a small phone.
    await tester.ensureVisible(find.byKey(const Key('kind.exchange')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('kind.exchange')));
    await settle(tester);
    expect(find.text('Add Exchange'), findsOneWidget);
    await pickFromAccount(tester, 'Travel');
    await tester.enterText(find.byKey(const Key('amount')), '100');
    await tester.enterText(find.byKey(const Key('title')), 'Test');
    await tester.enterText(find.byKey(const Key('received')), '5400');
    await tester.enterText(find.byKey(const Key('fee')), '3');
    await settle(tester);
    expect(find.textContaining('1 USD = 54 EGP'), findsOneWidget);

    await tester.tap(find.text('Save'));
    await settle(tester);

    final all = await entries(tester);
    expect(all.where((e) => e.type == EntryType.exchange), hasLength(1));
    final fee = all.singleWhere((e) => e.type == EntryType.expense);
    expect(fee.dayRateTo, 'EGP');
    final balances = (await tester.runAsync(
      () => latest(c, balancesProvider.future),
    ))!;
    Money balance(String code) =>
        balances.firstWhere((b) => b.account.currency == code).balance;
    expect(balance('USD'), usd(50000 - 10000 - 300));
    expect(balance('EGP'), egp(540000));
  });

  Future<void> startExchange(WidgetTester tester) async {
    await onboard(tester);
    await tester.runAsync(() async {
      final id = await c
          .read(accountsRepositoryProvider)
          .createBankAccount(name: 'Travel', currency: 'USD');
      await c
          .read(entriesRepositoryProvider)
          .logIncome(
            title: 'Test',
            accountId: id,
            amount: usd(50000),
            paidDate: CalendarDay.of(DateTime.now()),
            dayRate: DayRate(Rate.tryParse('54')!, 'EGP', RateKind.manual),
          );
    });
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    await openAdd(tester);
    // The types scroll sideways on a small phone.
    await tester.ensureVisible(find.byKey(const Key('kind.exchange')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('kind.exchange')));
    await settle(tester);
    await pickFromAccount(tester, 'Travel');
    await tester.enterText(find.byKey(const Key('amount')), '100');
    await tester.enterText(find.byKey(const Key('title')), 'Test');
    await tester.enterText(find.byKey(const Key('received')), '5400');
  }

  testWidgets('an Exchange with a Fee offline asks for the Fee\'s rate', (
    tester,
  ) async {
    await startExchange(tester);
    source.offline = true;
    await tester.runAsync(() async {
      final db = c.read(databaseProvider);
      await db.delete(db.cachedRates).go();
    });
    await tester.enterText(find.byKey(const Key('fee')), '3');
    await settle(tester);
    expect(find.text("Fee's rate"), findsOneWidget);
    expect(find.text('No rate yet. Tap to type one.'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('Type a rate to save'), findsOneWidget);
    final before = (await entries(tester)).length;

    await tapVisible(tester, find.byKey(const Key('dayRate')));
    await tester.enterText(find.byKey(const Key('rateField')), '50');
    await tester.tap(find.text('OK'));
    await settle(tester);
    await tester.tap(find.text('Save'));
    await settle(tester);
    final all = await entries(tester);
    expect(all.length, before + 2);
    final fee = all.singleWhere((e) => e.type == EntryType.expense);
    expect(fee.dayRate, '50');
    expect(fee.dayRateKind, RateKind.manual);
  });

  testWidgets('a typed Fee that is not an amount blocks Save', (tester) async {
    await startExchange(tester);
    final before = (await entries(tester)).length;
    await tester.enterText(find.byKey(const Key('fee')), 'abc');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('Enter an amount above zero'), findsOneWidget);
    expect((await entries(tester)).length, before);
  });

  testWidgets('Home says how many entries it could not count', (tester) async {
    await onboard(tester);
    await tester.runAsync(() async {
      await c
          .read(entriesRepositoryProvider)
          .logExpense(
            title: 'Test',
            accountId:
                (await c.read(accountsRepositoryProvider).cashWallet('USD')).id,
            amount: usd(1000),
            categoryId: (await latest(c, categoriesProvider.future)).first.id,
            paidDate: CalendarDay.of(DateTime.now()),
            dayRate: DayRate(Rate.tryParse('0.9')!, 'EGP', RateKind.manual),
          );
      await c
          .read(databaseProvider)
          .customStatement("UPDATE entries SET day_rate_to = 'EUR'");
    });
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    expect(find.text('Entries not counted, no rate yet: 1'), findsOneWidget);
  });

  testWidgets('Home shows the Display Currency equivalent at the latest rate', (
    tester,
  ) async {
    await onboard(tester);
    await tester.runAsync(() async {
      await c
          .read(entriesRepositoryProvider)
          .logIncome(
            title: 'Test',
            accountId: AccountsRepository.cashWalletId('EGP'),
            amount: egp(100000),
            paidDate: CalendarDay.of(DateTime.now()),
          );
    });
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    expect(find.textContaining('≈'), findsNothing);

    // Set in Settings (#39); Home only shows it.
    await tester.runAsync(
      () => c.read(settingsRepositoryProvider).setDisplayCurrency('USD'),
    );
    await settle(tester);

    // 1,000.00 EGP at 0.0185 is 18.50 USD, shown in whole units.
    // Under Money in only: the hero (nothing spent) says USD 0.
    expect(find.text('≈ \u2066USD 19\u2069'), findsOneWidget);
    expect(find.text('≈ \u2066USD 0\u2069'), findsWidgets);
    expect(find.text('Older rate, no network'), findsNothing);
  });

  testWidgets('Arabic, 320x568 at 1.3x: foreign Expense, Exchange and Home', (
    tester,
  ) async {
    await onboard(tester);
    await tester.runAsync(() async {
      await c.read(settingsRepositoryProvider).setDisplayCurrency('USD');
      await c
          .read(accountsRepositoryProvider)
          .createBankAccount(name: 'حساب السفر', currency: 'USD');
    });
    await pumpQirsh(tester, c, textScale: 1.3, phoneStorage: {'locale': 'ar'});
    expectRtl(tester, HomeScreen);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('تسجيل مصروف'));
    await settle(tester);
    await pickCurrency(tester, const Key('currencyPill'), 'USD');
    await tester.enterText(find.byKey(const Key('amount')), '10');
    await tester.enterText(find.byKey(const Key('title')), 'Test');
    await settle(tester);
    expectRtl(tester, AddEntryScreen);
    expect(tester.takeException(), isNull);

    // The types scroll sideways on a small phone.
    await tester.ensureVisible(find.byKey(const Key('kind.exchange')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('kind.exchange')));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('received')), '500');
    await settle(tester);
    expect(tester.takeException(), isNull);
  });
}
