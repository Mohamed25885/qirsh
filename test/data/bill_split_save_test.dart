import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/entries_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/data/rate_source.dart';
import 'package:qirsh/data/tables.dart';
import 'package:qirsh/domain/bill_split.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry.dart';
import 'package:qirsh/domain/entry_item.dart';
import 'package:qirsh/domain/ledger.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/rate.dart';
import 'package:qirsh/features/budgets/budgets_providers.dart';

import '../helpers.dart';

Money egp(int minor) => Money(minor, 'EGP');
Money usd(int minor) => Money(minor, 'USD');

/// What a finished Bill Split saves (#84, ADR 0034).
void main() {
  late ProviderContainer c;
  late FakeRateSource rates;
  late FakeClock clock;
  late String visa, bank, cash;
  late SplitPerson omar, sara;
  final day = CalendarDay(2026, 12, 12);

  setUp(() async {
    rates = FakeRateSource()..rates['USD>EGP'] = '50';
    clock = FakeClock()..now = DateTime.utc(2026, 12, 12, 18);
    c = makeContainer(rates: rates, clock: clock);
    await c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP');
    final accounts = c.read(accountsRepositoryProvider);
    await accounts.ensureCashWallet('EGP');
    cash = AccountsRepository.cashWalletId('EGP');
    visa = await accounts.createCreditCard(
      name: 'Visa',
      terms: CreditCardTerms(limit: egp(5000000), statementDay: 5, dueDay: 20),
    );
    bank = await accounts.createBankAccount(name: 'CIB', currency: 'EGP');
    omar = await c.read(peopleRepositoryProvider).named('Omar');
    sara = await c.read(peopleRepositoryProvider).named('Sara');
  });

  EntriesRepository entries() => c.read(entriesRepositoryProvider);

  BillSplit bill({
    String currency = 'EGP',
    String payer = splitMe,
    String? account,
    Map<String, String>? into,
  }) => BillSplit.start(currency: currency, day: day).copyWith(
    title: 'Abou Tarek',
    taxBp: 0,
    serviceBp: 0,
    people: [omar, sara],
    dishes: [
      SplitDish(
        name: 'Grill',
        price: 30000,
        eaters: [splitMe, omar.id, sara.id],
      ),
      SplitDish(name: 'Tea', price: 1000, eaters: [omar.id]),
    ],
    payer: payer,
    account: () => account ?? visa,
    into: into ?? {omar.id: cash, sara.id: bank},
  );

  Future<void> save(
    BillSplit split, {
    Map<RatePair, DayRate> rates = const {},
  }) => entries().logBill(split, title: split.title, rates: rates);

  Future<Map<String, int>> balances() async => {
    for (final b
        in await c.read(accountsRepositoryProvider).watchBalances().first)
      b.account.id: b.balance.minorUnits,
  };

  Future<CashFlow> flow([String currency = 'EGP']) => entries()
      .watchCashFlow(
        currency,
        CalendarDay(2026, 12, 1),
        CalendarDay(2027, 1, 1),
      )
      .first;

  Future<List<EntryItem>> confirmed() => entries().watchEntries().first;
  Future<List<EntryItem>> pending() => entries().watchPending().first;
  Future<EntryItem> paybackOf(SplitPerson p) async =>
      (await pending()).firstWhere((e) => e.person == p);

  test('the user paid: the card is charged the whole bill, only their share '
      'is spending, and the others owe a Payback each', () async {
    await c.read(billDraftRepositoryProvider).save(bill());
    await save(bill());
    expect((await balances())[visa], -31000);
    final before = await flow();
    expect(
      (before.moneyOut, before.moneyIn, before.externalIn),
      (egp(10000), egp(0), egp(0)),
    );
    final expense = (await confirmed()).singleWhere(
      (e) => e.type == EntryType.expense,
    );
    expect((expense.title, expense.amount), ('Abou Tarek', egp(10000)));
    expect(expense.categoryId, stableId('category/food'));
    expect(
      {
        for (final e in await confirmed())
          if (e.type == EntryType.transfer) e.person!.name: e.legs.single,
      },
      {
        'Omar': LegDraft(visa, egp(-11000)),
        'Sara': LegDraft(visa, egp(-10000)),
      },
    );
    final paybacks = await pending();
    expect(paybacks.every((e) => e.isPayback), isTrue);
    expect(paybacks.map((e) => e.billId).toSet(), {expense.billId});
    expect(
      {for (final e in paybacks) e.person!.name: e.legs.single},
      {'Omar': LegDraft(cash, egp(11000)), 'Sara': LegDraft(bank, egp(10000))},
    );
    // It is finished.
    expect(await c.read(billDraftRepositoryProvider).read(), isNull);
  });

  test('confirming a Payback raises its Account the day the money comes, from '
      'External and never as Income', () async {
    await save(bill());
    clock.now = DateTime.utc(2026, 12, 15, 9);
    final payback = await paybackOf(omar);
    await entries().confirm(payback.id, paidDate: CalendarDay(2026, 12, 15));
    expect((await balances())[cash], 11000);
    final after = await flow();
    expect(
      (after.moneyOut, after.moneyIn, after.externalIn),
      (egp(10000), egp(0), egp(11000)),
    );
    final entry = (await confirmed()).firstWhere((e) => e.id == payback.id);
    expect(entry.paidDate, CalendarDay(2026, 12, 15));
    expect((await pending()).single.person, sara);
  });

  test('a Payback can go into another Account than planned', () async {
    await save(bill());
    final payback = await paybackOf(omar);
    await entries().update(payback.id, accountId: bank);
    await entries().confirm(payback.id);
    expect((await balances())[bank], 11000);
  });

  test('a Payback never moves to a Credit Card', () async {
    await save(bill());
    final payback = await paybackOf(omar);
    await expectLater(
      entries().update(payback.id, accountId: visa),
      throwsArgumentError,
    );
  });

  test('a deposit bigger than the share lowers the budget, also through an '
      'Account in another currency', () async {
    final dollars = await c
        .read(accountsRepositoryProvider)
        .createBankAccount(name: 'Dollars', currency: 'USD');
    rates.rates['EGP>USD'] = '0.02';
    await save(
      bill(account: dollars).copyWith(deposit: 15000, depositBy: () => splitMe),
    );
    final spent = await c
        .read(budgetsRepositoryProvider)
        .watchSpending(
          currency: 'EGP',
          from: CalendarDay(2026, 12, 1),
          before: CalendarDay(2027, 1, 1),
        )
        .first;
    expect(spent.confirmedOut, -5000);
  });

  test('without the Food Category the share is in Other', () async {
    final other = stableId('category/other');
    await c
        .read(categoriesRepositoryProvider)
        .delete(stableId('category/food'), moveTo: other);
    await save(bill());
    final expense = (await confirmed()).singleWhere(
      (e) => e.type == EntryType.expense,
    );
    expect(expense.categoryId, other);
  });

  test('someone else paid: only the share, from the Account picked', () async {
    await save(bill(payer: omar.id, account: cash, into: const {}));
    final entry = (await confirmed()).single;
    expect(entry.type, EntryType.expense);
    expect(entry.legs, [LegDraft(cash, egp(-10000))]);
    expect(await pending(), isEmpty);
    expect((await balances())[visa], 0);
  });

  test('a bill the user is not in cannot be saved', () async {
    await expectLater(save(bill().without(splitMe)), throwsArgumentError);
    expect(await confirmed(), isEmpty);
  });

  test("the user's deposit is not spending again: what is left of it comes "
      'back as a Refund', () async {
    await save(bill().copyWith(deposit: 15000, depositBy: () => splitMe));
    // 310.00 less the deposit of 150.00.
    expect((await balances())[visa], -16000);
    final refund = (await confirmed()).singleWhere(
      (e) => e.type == EntryType.refund,
    );
    expect(refund.amount, egp(5000));
    expect(await pending(), hasLength(2));
  });

  test("another's deposit is taken off their Payback", () async {
    await save(bill().copyWith(deposit: 11000, depositBy: () => omar.id));
    expect((await balances())[visa], -20000);
    expect((await pending()).single.person, sara);
  });

  test('a bill in another currency is converted into each Account', () async {
    final dollars = await c
        .read(accountsRepositoryProvider)
        .createBankAccount(name: 'Dollars', currency: 'USD');
    await save(
      bill(currency: 'USD', into: {omar.id: dollars, sara.id: cash}),
      rates: {
        ('USD', 'EGP'): DayRate(Rate.tryParse('51')!, 'EGP', RateKind.manual),
      },
    );
    expect((await balances())[visa], -31000 * 51);
    final fromSara = await paybackOf(sara);
    expect((fromSara.original, fromSara.amount), (usd(10000), egp(510000)));
    final fromOmar = await paybackOf(omar);
    expect((fromOmar.original, fromOmar.amount), (null, usd(11000)));
    await entries().confirm(fromSara.id);
    await entries().confirm(fromOmar.id);
    final now = await balances();
    expect((now[cash], now[dollars]), (510000, 11000));
    // In the bill's currency too, money from External comes in.
    expect((await flow('USD')).externalIn, usd(21000));
    expect((await flow('USD')).moneyIn, usd(0));
  });

  test('with no rate nothing at all is saved', () async {
    rates.offline = true;
    final split = bill(currency: 'USD');
    await c.read(billDraftRepositoryProvider).save(split);
    await expectLater(save(split), throwsA(isA<RateUnavailableException>()));
    expect(await confirmed(), isEmpty);
    expect(await pending(), isEmpty);
    expect(await c.read(billDraftRepositoryProvider).read(), isNotNull);
  });

  test('during a Trip the Expense is on it', () async {
    await c
        .read(tripsRepositoryProvider)
        .save(
          name: 'Vietnam',
          start: CalendarDay(2026, 12, 10),
          end: CalendarDay(2026, 12, 20),
          budget: egp(1000000),
          currencies: const ['EGP'],
        );
    await save(bill());
    final onTrip = (await confirmed()).where((e) => e.tripId != null);
    expect(onTrip.map((e) => e.type), contains(EntryType.expense));
  });

  test('a deleted Person still has a name on their Entries', () async {
    await save(bill());
    final db = c.read(databaseProvider);
    await db.customStatement('UPDATE people SET deleted = 1');
    expect((await pending()).map((e) => e.person!.name).toSet(), {
      'Omar',
      'Sara',
    });
  });

  test('what was picked on Add Expense goes with the share, and a first Cash '
      'Wallet is created', () async {
    final db = c.read(databaseProvider);
    final transport = stableId('category/transport');
    final wallet = AccountsRepository.cashWalletId('USD');
    await entries().logBill(
      bill(
        currency: 'USD',
        account: wallet,
        into: {omar.id: wallet, sara.id: wallet},
      ).copyWith(category: transport, description: 'Taxi home', trip: ''),
      title: 'Taxi',
    );
    final saved = await db.select(db.entries).get();
    final mine = saved.singleWhere((e) => e.type == EntryType.expense);
    expect((mine.categoryId, mine.description), (transport, 'Taxi home'));
    final others = saved.where((e) => e.type == EntryType.transfer);
    expect(others, isNotEmpty);
    expect(others.map((e) => e.description).toSet(), {null});
    final accounts = await db.select(db.accounts).get();
    expect(accounts.where((a) => a.id == wallet), hasLength(1));
  });

  group('a split of something that waits to be checked', () {
    Future<List<String>> live() async {
      final db = c.read(databaseProvider);
      return [
        for (final e in await db.select(db.entries).get())
          if (!e.deleted) e.id,
      ];
    }

    Future<String> receipt() => entries().logPendingExpense(
      title: 'Abou Tarek',
      accountId: visa,
      amount: egp(31000),
      categoryId: stableId('category/food'),
      paidDate: day,
    );

    test('takes its Pending Entry away', () async {
      final id = await receipt();
      await save(bill().copyWith(source: id));
      expect(await live(), isNot(contains(id)));
      expect(await live(), isNotEmpty);
    });

    test('takes its Reading Job away', () async {
      final jobs = c.read(readingJobsRepositoryProvider);
      final id = await jobs.add(Uint8List(1), clock.now);
      await save(bill().copyWith(source: id));
      expect(await jobs.watch().first, isEmpty);
    });

    test('is over once that was confirmed, and not before', () async {
      final drafts = c.read(billDraftRepositoryProvider);
      final id = await receipt();
      await drafts.save(bill().copyWith(source: id));
      expect((await drafts.read())?.source, id);
      await entries().confirm(id);
      expect(await drafts.read(), isNull);
    });

    test('is over once its receipt was added by hand', () async {
      final drafts = c.read(billDraftRepositoryProvider);
      final jobs = c.read(readingJobsRepositoryProvider);
      final id = await jobs.add(Uint8List(1), clock.now);
      await drafts.save(bill().copyWith(source: id));
      expect(await drafts.read(), isNotNull);
      await jobs.remove(id);
      expect(await drafts.read(), isNull);
    });
  });
}
