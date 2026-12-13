import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/database.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/data/entries_repository.dart';
import 'package:qirsh/data/rate_source.dart';
import 'package:qirsh/domain/account.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry.dart';
import 'package:qirsh/domain/ledger.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/rate.dart';
import 'package:qirsh/features/entries/entries_providers.dart';

import '../helpers.dart';

Money egp(int minor) => Money(minor, 'EGP');
Money usd(int minor) => Money(minor, 'USD');

void main() {
  late ProviderContainer c;
  late FakeRateSource source;
  late FakeClock clock;
  late String egpWallet, usdWallet, bank, foodId, feesId;
  final day = CalendarDay(2026, 12, 12);
  final earlier = CalendarDay(2026, 12, 5);

  setUp(() async {
    source = FakeRateSource()..rates['USD>EGP'] = '54.2';
    clock = FakeClock();
    c = makeContainer(clock: clock, rates: source);
    await c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP');
    final accounts = c.read(accountsRepositoryProvider);
    egpWallet = AccountsRepository.cashWalletId('EGP');
    usdWallet = (await accounts.cashWallet('USD')).id;
    bank = await accounts.createBankAccount(name: 'CIB', currency: 'USD');
    final categories = await latest(c, categoriesProvider.future);
    foodId = categories.first.id;
    feesId = categories.firstWhere((x) => x.builtIn == 'fees').id;
  });

  EntriesRepository repo() => c.read(entriesRepositoryProvider);
  Future<CashFlow> flow() async =>
      (await latest<CashFlow?>(c, thisMonthCashFlowProvider.future))!;
  Future<Money> balanceOf(String id) async => (await latest(
    c,
    balancesProvider.future,
  )).firstWhere((b) => b.account.id == id).balance;
  Future<List<Entry>> entries() =>
      c.read(databaseProvider).select(c.read(databaseProvider).entries).get();

  test(
    'a foreign Expense converts with the Day\'s Rate, kept on the Entry',
    () async {
      await repo().logExpense(
        title: 'Test',
        accountId: usdWallet,
        amount: usd(1000),
        categoryId: foodId,
        paidDate: day,
      );
      expect((await flow()).moneyOut, egp(54200));
      final e = (await entries()).single;
      expect(e.dayRate, '54.2');
      expect(e.dayRateTo, 'EGP');
      expect(e.dayRateKind, RateKind.fetched);
      expect(await balanceOf(usdWallet), usd(-1000));
    },
  );

  test('the converted value does not change when rates move later', () async {
    await repo().logExpense(
      title: 'Test',
      accountId: usdWallet,
      amount: usd(1000),
      categoryId: foodId,
      paidDate: day,
    );
    source.rates['USD>EGP'] = '99';
    await repo().logExpense(
      title: 'Test',
      accountId: usdWallet,
      amount: usd(1000),
      categoryId: foodId,
      paidDate: earlier,
    );
    // The first kept 54.2; the second is another day, so it fetched 99.
    expect((await flow()).moneyOut, egp(54200 + 99000));
  });

  test('an Entry in the Default Currency has no rate', () async {
    await repo().logExpense(
      title: 'Test',
      accountId: egpWallet,
      amount: egp(500),
      categoryId: foodId,
      paidDate: day,
    );
    final e = (await entries()).single;
    expect(e.dayRate, isNull);
    expect(source.calls, isEmpty);
  });

  test('overriding the rate changes the Entry\'s converted value', () async {
    await repo().logExpense(
      title: 'Test',
      accountId: usdWallet,
      amount: usd(1000),
      categoryId: foodId,
      paidDate: day,
      dayRate: DayRate(Rate.tryParse('50')!, 'EGP', RateKind.manual),
    );
    expect((await flow()).moneyOut, egp(50000));
    expect((await entries()).single.dayRateKind, RateKind.manual);
    expect(source.calls, isEmpty);
  });

  test(
    'offline, the cached rate of another day is kept and marked stale',
    () async {
      await repo().logExpense(
        title: 'Test',
        accountId: usdWallet,
        amount: usd(100),
        categoryId: foodId,
        paidDate: earlier,
      );
      source.offline = true;
      await repo().logExpense(
        title: 'Test',
        accountId: usdWallet,
        amount: usd(1000),
        categoryId: foodId,
        paidDate: day,
      );
      final stale = (await entries()).where((e) => e.paidDate == '2026-12-12');
      expect(stale.single.dayRate, '54.2');
      expect(stale.single.dayRateKind, RateKind.stale);
      expect((await flow()).moneyOut, egp(5420 + 54200));
    },
  );

  test(
    'offline with no rate at all, saving is refused until one is typed',
    () async {
      source.offline = true;
      await expectLater(
        repo().logExpense(
          title: 'Test',
          accountId: usdWallet,
          amount: usd(1000),
          categoryId: foodId,
          paidDate: day,
        ),
        throwsA(isA<RateUnavailableException>()),
      );
      expect(await entries(), isEmpty);
      await repo().logExpense(
        title: 'Test',
        accountId: usdWallet,
        amount: usd(1000),
        categoryId: foodId,
        paidDate: day,
        dayRate: DayRate(Rate.tryParse('48.5')!, 'EGP', RateKind.manual),
      );
      expect((await flow()).moneyOut, egp(48500));
    },
  );

  test(
    'Income, a Refund and External money in a foreign currency convert',
    () async {
      await repo().logIncome(
        title: 'Test',
        accountId: bank,
        amount: usd(200),
        paidDate: day,
      );
      await repo().logTransfer(
        title: 'Test',
        fromAccountId: null,
        toAccountId: usdWallet,
        amount: usd(100),
        paidDate: day,
      );
      final f = await flow();
      expect(f.moneyIn, egp(10840));
      expect(f.externalIn, egp(5420));
    },
  );

  group('a Cash Wallet for a new currency', () {
    Future<bool> exists(String id) async => (await latest(
      c,
      balancesProvider.future,
    )).any((b) => b.account.id == id);

    test('is not created by looking at it', () async {
      final pending = await c
          .read(accountsRepositoryProvider)
          .pendingCashWallet('VND');
      expect(pending.id, AccountsRepository.cashWalletId('VND'));
      expect(await exists(pending.id), isFalse);
    });

    test('is created when an Entry in that currency is saved', () async {
      final id = AccountsRepository.cashWalletId('VND');
      expect(await exists(id), isFalse);
      await repo().logExpense(
        title: 'Test',
        accountId: id,
        amount: Money(5000, 'VND'),
        categoryId: foodId,
        paidDate: day,
        dayRate: DayRate(Rate.tryParse('0.002')!, 'EGP', RateKind.manual),
      );
      expect(await exists(id), isTrue);
      expect(await balanceOf(id), Money(-5000, 'VND'));
    });

    test('is not created when the save fails', () async {
      final id = AccountsRepository.cashWalletId('VND');
      source.offline = true;
      await expectLater(
        repo().logExpense(
          title: 'Test',
          accountId: id,
          amount: Money(5000, 'VND'),
          categoryId: foodId,
          paidDate: day,
        ),
        throwsA(isA<RateUnavailableException>()),
      );
      expect(await exists(id), isFalse);
    });

    test('is not made up for another account id', () async {
      await expectLater(
        repo().logExpense(
          title: 'Test',
          accountId: 'nope',
          amount: Money(5000, 'VND'),
          categoryId: foodId,
          paidDate: day,
        ),
        throwsArgumentError,
      );
    });
  });

  group('an Entry whose rate targets another currency', () {
    Future<void> retarget() async {
      await repo().logExpense(
        title: 'Test',
        accountId: usdWallet,
        amount: usd(1000),
        categoryId: foodId,
        paidDate: day,
      );
      // As if the Default Currency was EUR when it was saved: 10.00 USD is
      // 9.00 EUR.
      final db = c.read(databaseProvider);
      await db.customStatement(
        "UPDATE entries SET day_rate = '0.9', day_rate_to = 'EUR'",
      );
    }

    test('goes a second hop at the latest rate, marked approximate', () async {
      source.rates['EUR>EGP'] = '60';
      await retarget();
      final f = await flow();
      // 9.00 EUR at 60 is 540.00 EGP.
      expect(f.moneyOut, egp(54000));
      expect(f.approximate, isTrue);
      expect(f.uncounted, 0);
    });

    test('with no rate at all is counted as not counted', () async {
      await retarget();
      final f = await flow();
      expect(f.moneyOut, egp(0));
      expect(f.uncounted, 1);
    });
  });

  test('a Transfer between two foreign Accounts needs no rate', () async {
    source.offline = true;
    await repo().logTransfer(
      title: 'Test',
      fromAccountId: usdWallet,
      toAccountId: bank,
      amount: usd(100),
      paidDate: day,
    );
    expect((await entries()).single.dayRate, isNull);
  });

  test('a Cash Wallet is created once for a new currency', () async {
    final accounts = c.read(accountsRepositoryProvider);
    final vnd = await accounts.cashWallet('VND');
    expect(vnd.type, AccountType.cashWallet);
    expect(vnd.currency, 'VND');
    expect((await accounts.cashWallet('VND')).id, vnd.id);
    final all = await latest(c, balancesProvider.future);
    expect(all.where((b) => b.account.currency == 'VND'), hasLength(1));
  });

  group('Exchange', () {
    setUp(() async {
      await repo().logIncome(
        title: 'Test',
        accountId: bank,
        amount: usd(50000),
        paidDate: day,
      );
    });

    test('moves money between currencies and keeps the implied rate', () async {
      final id = await repo().logExchange(
        title: 'Test',
        feeTitle: 'Fee',
        fromAccountId: bank,
        toAccountId: egpWallet,
        sent: usd(10000),
        received: egp(540000),
        paidDate: day,
      );
      expect(await balanceOf(bank), usd(40000));
      expect(await balanceOf(egpWallet), egp(540000));
      final e = (await entries()).firstWhere((e) => e.id == id);
      expect(e.type, EntryType.exchange);
      expect(e.dayRate, '54');
      expect(e.dayRateTo, 'EGP');
      expect(e.dayRateKind, RateKind.implied);
      // Not spending, not Income.
      final f = await flow();
      expect(f.moneyOut, egp(0));
      expect(f.moneyIn, egp(2710000));
    });

    test('its Fee is saved as its own Expense in the Fees Category', () async {
      await repo().logExchange(
        title: 'Test',
        feeTitle: 'Fee',
        fromAccountId: bank,
        toAccountId: egpWallet,
        sent: usd(10000),
        received: egp(540000),
        paidDate: day,
        fee: usd(300),
      );
      expect(await balanceOf(bank), usd(50000 - 10000 - 300));
      final all = await entries();
      final fee = all.singleWhere((e) => e.type == EntryType.expense);
      expect(fee.categoryId, feesId);
      expect((await flow()).moneyOut, egp(16260));
    });

    test('offline, a typed rate for the Fee lets the Exchange save', () async {
      source.offline = true;
      final db = c.read(databaseProvider);
      await db.delete(db.cachedRates).go();
      await repo().logExchange(
        title: 'Test',
        feeTitle: 'Fee',
        fromAccountId: bank,
        toAccountId: egpWallet,
        sent: usd(10000),
        received: egp(540000),
        paidDate: earlier,
        fee: usd(300),
        feeRate: DayRate(Rate.tryParse('50')!, 'EGP', RateKind.manual),
      );
      final fee = (await entries()).singleWhere(
        (e) => e.type == EntryType.expense,
      );
      expect(fee.dayRate, '50');
      expect(fee.dayRateKind, RateKind.manual);
    });

    test('the missing-rate error names the currencies', () async {
      source.offline = true;
      final db = c.read(databaseProvider);
      await db.delete(db.cachedRates).go();
      await expectLater(
        repo().logExchange(
          title: 'Test',
          feeTitle: 'Fee',
          fromAccountId: bank,
          toAccountId: egpWallet,
          sent: usd(10000),
          received: egp(540000),
          paidDate: earlier,
          fee: usd(300),
        ),
        throwsA(
          isA<RateUnavailableException>()
              .having((e) => e.from, 'from', 'USD')
              .having((e) => e.to, 'to', 'EGP'),
        ),
      );
    });

    test(
      'works between two foreign currencies, e.g. cash for a trip',
      () async {
        final vnd = (await c.read(accountsRepositoryProvider).cashWallet('VND'))
            .id;
        await repo().logExchange(
          title: 'Test',
          feeTitle: 'Fee',
          fromAccountId: bank,
          toAccountId: vnd,
          sent: usd(10000),
          received: Money(2500000, 'VND'),
          paidDate: day,
        );
        expect(await balanceOf(vnd), Money(2500000, 'VND'));
        expect(
          (await entries())
              .singleWhere((e) => e.type == EntryType.exchange)
              .dayRate,
          '25000',
        );
      },
    );

    test(
      'refuses the same currency, and saves nothing when it fails',
      () async {
        final other = await c
            .read(accountsRepositoryProvider)
            .createBankAccount(name: 'Other', currency: 'USD');
        await expectLater(
          repo().logExchange(
            title: 'Test',
            feeTitle: 'Fee',
            fromAccountId: bank,
            toAccountId: other,
            sent: usd(100),
            received: usd(100),
            paidDate: day,
          ),
          throwsArgumentError,
        );
        source.offline = true;
        final db = c.read(databaseProvider);
        await db.delete(db.cachedRates).go();
        await expectLater(
          repo().logExchange(
            title: 'Test',
            feeTitle: 'Fee',
            fromAccountId: bank,
            toAccountId: egpWallet,
            sent: usd(100),
            received: egp(5400),
            paidDate: earlier,
            fee: usd(1),
          ),
          throwsA(isA<RateUnavailableException>()),
        );
        expect(await entries(), hasLength(1)); // only the Income
      },
    );
  });

  group('Display Currency', () {
    test('is optional, and can be set and cleared', () async {
      final settings = c.read(settingsRepositoryProvider);
      expect(
        (await latest(c, settingsProvider.future))!.displayCurrency,
        isNull,
      );
      await settings.setDisplayCurrency('USD');
      expect(
        (await latest(c, settingsProvider.future))!.displayCurrency,
        'USD',
      );
      await settings.setDisplayCurrency(null);
      expect(
        (await latest(c, settingsProvider.future))!.displayCurrency,
        isNull,
      );
    });

    test('cannot be the Default Currency or a non-currency', () async {
      final settings = c.read(settingsRepositoryProvider);
      await expectLater(
        settings.setDisplayCurrency('EGP'),
        throwsArgumentError,
      );
      await expectLater(
        settings.setDisplayCurrency('XYZ'),
        throwsArgumentError,
      );
    });

    test('its equivalent uses the latest rate', () async {
      source.rates['EGP>USD'] = '0.0185';
      await c.read(settingsRepositoryProvider).setDisplayCurrency('USD');
      final lookup = (await latest(c, displayRateProvider.future))!;
      expect(lookup.rate.toString(), '0.0185');
      expect(lookup.stale, isFalse);
      expect(source.calls, ['EGP>USD@latest']);
    });

    test('is absent when none is set', () async {
      expect(await latest(c, displayRateProvider.future), isNull);
    });

    test('offline it uses the last rate, marked stale', () async {
      source.rates['EGP>USD'] = '0.0185';
      await c.read(settingsRepositoryProvider).setDisplayCurrency('USD');
      expect((await latest(c, displayRateProvider.future))!.stale, isFalse);
      clock.now = DateTime.utc(2026, 12, 14);
      source.offline = true;
      c.invalidate(displayRateProvider);
      final lookup = (await latest(c, displayRateProvider.future))!;
      expect(lookup.rate.toString(), '0.0185');
      expect(lookup.stale, isTrue);
    });
  });
}
