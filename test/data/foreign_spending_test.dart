import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/entries_repository.dart';
import 'package:qirsh/data/installments_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/data/rate_source.dart';
import 'package:qirsh/data/tables.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry.dart';
import 'package:qirsh/domain/entry_item.dart';
import 'package:qirsh/domain/exchange_rate_snapshot.dart';
import 'package:qirsh/domain/installment.dart';
import 'package:qirsh/domain/installment_fee.dart';
import 'package:qirsh/domain/installment_plan.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/obligation.dart';
import 'package:qirsh/domain/rate.dart';
import 'package:qirsh/features/budgets/budgets_providers.dart';

import '../helpers.dart';

Money egp(int minor) => Money(minor, 'EGP');
Money usd(int minor) => Money(minor, 'USD');
DayRate typed(String rate, String to) =>
    DayRate(Rate.tryParse(rate)!, to, RateKind.manual);

/// Spending in another currency than the Account's (ADR 0025).
void main() {
  late ProviderContainer c;
  late FakeRateSource rates;
  late FakeClock clock;
  late String visa, usdBank;
  final today = CalendarDay(2026, 12, 12);
  final food = stableId('category/food');

  setUp(() async {
    rates = FakeRateSource()
      ..rates['USD>EGP'] = '49.4'
      ..rates['EUR>EGP'] = '57'
      ..rates['EUR>USD'] = '1.15';
    clock = FakeClock();
    c = makeContainer(rates: rates, clock: clock);
    await c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP');
    final accounts = c.read(accountsRepositoryProvider);
    visa = await accounts.createCreditCard(
      name: 'Visa',
      terms: CreditCardTerms(limit: egp(5000000), statementDay: 5, dueDay: 20),
    );
    usdBank = await accounts.createBankAccount(
      name: 'Dollars',
      currency: 'USD',
      openingBalance: usd(100000),
    );
  });

  EntriesRepository entries() => c.read(entriesRepositoryProvider);
  InstallmentsRepository plans() => c.read(installmentsRepositoryProvider);
  Future<List<EntryItem>> live() => entries().watchEntries().first;
  Future<EntryItem> entry(String id) async =>
      (await live()).firstWhere((e) => e.id == id);
  Future<Money> balance(String id) =>
      c.read(accountsRepositoryProvider).balanceOf(id);

  Future<String> dinner({
    String? account,
    Money? amount,
    DayRate? conversion,
    DayRate? dayRate,
    Money? fee,
  }) => entries().logExpense(
    title: 'Dinner',
    accountId: account ?? visa,
    amount: amount ?? usd(2000),
    categoryId: food,
    paidDate: today,
    conversion: conversion,
    dayRate: dayRate,
    fee: fee,
    feeTitle: 'Foreign transaction fee',
  );

  test('USD 20 on an EGP card: the Leg is converted, the original kept, and '
      'the fee is its own Expense in Fees', () async {
    final id = await dinner(fee: egp(2964));
    final e = await entry(id);
    expect(e.legs.single.amount, egp(-98800));
    expect(e.original, usd(2000));
    expect(e.originalRate!.rate, Rate.tryParse('49.4'));
    expect(e.originalRate!.to, 'EGP');
    expect(e.originalRate!.kind, RateKind.fetched);
    // The Account is in the Default Currency, so no other rate is needed.
    expect(e.dayRate, isNull);
    expect(e.shownIn('EGP'), (amount: egp(98800), original: usd(2000)));

    final fee = (await live()).firstWhere((e) => e.id != id);
    expect(fee.title, 'Foreign transaction fee');
    expect(fee.type, EntryType.expense);
    expect(fee.categoryId, stableId('category/fees'));
    expect(fee.legs.single.amount, egp(-2964));
    expect(fee.legs.single.accountId, visa);
    expect(fee.original, isNull);
    expect(await balance(visa), egp(-101764));
  });

  test('a typed rate wins, also offline; with none it says which is missing '
      'and saves nothing, the fee included', () async {
    rates.offline = true;
    await expectLater(
      dinner(fee: egp(100)),
      throwsA(
        isA<RateUnavailableException>()
            .having((e) => e.from, 'from', 'USD')
            .having((e) => e.to, 'to', 'EGP'),
      ),
    );
    expect(await live(), isEmpty);
    final e = await entry(await dinner(conversion: typed('50', 'EGP')));
    expect(e.legs.single.amount, egp(-100000));
    expect(e.originalRate!.kind, RateKind.manual);
  });

  test('a fee that cannot be saved leaves no spend behind', () async {
    await expectLater(dinner(fee: usd(100)), throwsArgumentError);
    await expectLater(dinner(fee: egp(0)), throwsArgumentError);
    expect(await live(), isEmpty);
  });

  test('a fee needs a foreign amount, a rate must be to the Account\'s '
      'currency, and an amount too small to convert is refused', () async {
    await expectLater(
      dinner(amount: egp(1000), fee: egp(100)),
      throwsArgumentError,
    );
    await expectLater(
      dinner(amount: egp(1000), conversion: typed('2', 'EGP')),
      throwsArgumentError,
    );
    await expectLater(
      dinner(conversion: typed('2', 'USD')),
      throwsArgumentError,
    );
    await expectLater(
      dinner(amount: usd(1), conversion: typed('0.001', 'EGP')),
      throwsArgumentError,
    );
    expect(await live(), isEmpty);
  });

  test('paying in the Default Currency from a foreign Account uses one rate, '
      'both ways', () async {
    final e = await entry(
      await dinner(
        account: usdBank,
        amount: egp(100000),
        conversion: typed('0.02', 'USD'),
      ),
    );
    expect(e.legs.single.amount, usd(-2000));
    expect(e.original, egp(100000));
    expect(e.dayRate!.rate, Rate.tryParse('50'));
    expect(e.dayRate!.to, 'EGP');
    expect(e.shownIn('EGP').amount, egp(100000));
  });

  test('a spend in the Default Currency counts as exactly what was paid, '
      'whatever Day\'s Rate is passed beside it', () async {
    for (final minor in [10000, 500, 100000]) {
      final e = await entry(
        await dinner(
          account: usdBank,
          amount: egp(minor),
          conversion: typed('0.0202429', 'USD'),
          // Left over on the form from another currency.
          dayRate: typed('60', 'EGP'),
        ),
      );
      expect(e.shownIn('EGP').amount, egp(minor));
      expect(e.flowIn('EGP').net, egp(-minor));
      expect(e.dayRate!.rate, isNot(Rate.tryParse('60')));
    }
    final from = CalendarDay(2026, 12, 1), before = CalendarDay(2027, 1, 1);
    final flow = await entries().watchCashFlow('EGP', from, before).first;
    expect(flow.moneyOut, egp(110500));
    final spend = await c
        .read(budgetsRepositoryProvider)
        .watchSpending(currency: 'EGP', from: from, before: before)
        .first;
    expect(spend.confirmedOut, 110500);
  });

  test('three currencies: the original, the Account\'s and the Default '
      'Currency each keep their rate', () async {
    final id = await dinner(
      account: usdBank,
      amount: Money(1000, 'EUR'),
      fee: usd(30),
    );
    final e = await entry(id);
    expect(e.legs.single.amount, usd(-1150));
    expect(e.originalRate!.to, 'USD');
    expect(e.dayRate!.rate, Rate.tryParse('49.4'));
    expect(e.shownIn('EGP'), (amount: egp(56810), original: Money(1000, 'EUR')));
    final fee = (await live()).firstWhere((e) => e.id != id);
    expect(fee.dayRate!.rate, Rate.tryParse('49.4'));
  });

  test('editing the amount or the rate converts again; another edit leaves '
      'the numbers alone', () async {
    final id = await dinner();
    await entries().update(id, title: 'Late dinner');
    expect((await entry(id)).legs.single.amount, egp(-98800));
    await entries().update(id, amount: usd(3000));
    var e = await entry(id);
    expect(e.original, usd(3000));
    expect(e.legs.single.amount, egp(-148200));
    // The statement came: the bank used another rate.
    await entries().update(id, conversion: typed('50', 'EGP'));
    e = await entry(id);
    expect(e.legs.single.amount, egp(-150000));
    expect(e.originalRate!.kind, RateKind.manual);
    await expectLater(entries().update(id, amount: egp(1)), throwsArgumentError);
    await expectLater(
      entries().update(id, conversion: typed('50', 'USD')),
      throwsArgumentError,
    );
  });

  test('editing the rate of a Default Currency spend keeps both rates in '
      'step', () async {
    final id = await dinner(
      account: usdBank,
      amount: egp(100000),
      conversion: typed('0.02', 'USD'),
    );
    await entries().update(id, conversion: typed('0.025', 'USD'));
    final e = await entry(id);
    expect(e.legs.single.amount, usd(-2500));
    expect(e.dayRate!.rate, Rate.tryParse('40'));
  });

  test('only a converted Entry takes a conversion rate', () async {
    final id = await dinner(amount: egp(1000));
    await expectLater(
      entries().update(id, conversion: typed('2', 'EGP')),
      throwsArgumentError,
    );
  });

  test('a copy spends the original again at today\'s rate, without the '
      'fee', () async {
    final id = await dinner(fee: egp(100));
    rates.rates['USD>EGP'] = '60';
    // The copy is paid on another day, so its rate is fetched.
    clock.now = DateTime.utc(2026, 12, 14, 9);
    final copy = await entry(await entries().duplicate(id));
    expect(copy.original, usd(2000));
    expect(copy.legs.single.amount, egp(-120000));
    expect(await live(), hasLength(3));
  });

  test('a Pending import on a card in another currency is converted and '
      'confirms as it is', () async {
    final id = await entries().logPendingExpense(
      title: 'Taxi',
      accountId: visa,
      amount: usd(1000),
      categoryId: food,
      paidDate: today,
    );
    expect(await balance(visa), egp(0));
    await entries().confirm(id);
    expect(await balance(visa), egp(-49400));
    expect((await entry(id)).original, usd(1000));
  });

  test('confirming a converted import can add the fee, and only then', () async {
    Future<String> pending(Money amount) => entries().logPendingExpense(
      title: 'Taxi',
      accountId: visa,
      amount: amount,
      categoryId: food,
      paidDate: today,
    );
    final own = await pending(egp(1000));
    await expectLater(entries().confirm(own, fee: egp(50)), throwsArgumentError);
    expect(await live(), isEmpty);
    final id = await pending(usd(1000));
    await entries().confirm(id, fee: egp(1482), feeTitle: 'Bank fee');
    expect(await balance(visa), egp(-49400 - 1482));
    final fee = (await live()).firstWhere((e) => e.id != id);
    expect(fee.title, 'Bank fee');
    expect(fee.categoryId, stableId('category/fees'));

    // Two taps at once: one confirms, the other is refused.
    final twice = await pending(usd(1000));
    final results = await Future.wait([
      for (var i = 0; i < 2; i++)
        entries()
            .confirm(twice, fee: egp(500))
            .then((_) => true, onError: (_) => false),
    ]);
    expect(results.where((ok) => ok), hasLength(1));
    expect(await live(), hasLength(4));
  });

  test('an import confirms with its fee after the Default Currency '
      'changed', () async {
    final id = await entries().logPendingExpense(
      title: 'Taxi',
      accountId: usdBank,
      amount: Money(1000, 'EUR'),
      categoryId: food,
      paidDate: today,
    );
    rates.rates['USD>GBP'] = '0.8';
    await c.read(settingsRepositoryProvider).setDefaultCurrency('GBP');
    await entries().confirm(id, fee: usd(50));
    final fee = (await live()).firstWhere((e) => e.id != id);
    expect(fee.dayRate!.to, 'GBP');
  });

  group('Installments', () {
    Future<String> plan() => plans().addPlan(
      name: 'Laptop',
      principal: egp(1200000),
      rateBp: 0,
      method: FinancingMethod.flat,
      months: 12,
      firstDue: today,
      accountId: visa,
    );
    Future<InstallmentPlan> read(String id) async =>
        (await plans().watchPlans().first).firstWhere((p) => p.id == id);

    Future<String> pay(
      String planId, {
      Money? amount,
      DayRate? conversion,
      Money? fee,
      String? account,
    }) => plans().payInstallment(
      planId: planId,
      index: 0,
      amount: amount ?? egp(100000),
      accountId: account ?? usdBank,
      paidDate: today,
      conversion: conversion,
      fee: fee,
      feeTitle: 'Foreign transaction fee',
    );
    Future<int> paid(String planId) async => (await c
            .read(databaseProvider)
            .select(c.read(databaseProvider).installmentPayments)
            .get())
        .where((p) => p.planId == planId && !p.deleted)
        .fold<int>(0, (sum, p) {
          expect(p.currency, 'EGP');
          return sum + p.amount;
        });

    test('an EGP Installment paid from a USD Account counts in EGP, moves '
        'USD, and keeps its fee apart', () async {
      final planId = await plan();
      final id = await pay(
        planId,
        conversion: typed('0.02', 'USD'),
        fee: usd(60),
      );
      final e = await entry(id);
      expect(e.type, EntryType.installment);
      expect(e.legs.single.amount, usd(-2000));
      expect(e.original, egp(100000));
      expect(await paid(planId), 100000);
      expect(await balance(usdBank), usd(97940));
      final fee = (await live()).firstWhere((e) => e.id != id);
      expect(fee.categoryId, stableId('category/fees'));
      expect(fee.legs.single.amount, usd(-60));
      // Paid in full, so nothing waits.
      expect(await entries().watchPending().first, isEmpty);
    });

    test('with no rate it is refused and nothing is recorded', () async {
      final planId = await plan();
      rates.offline = true;
      await expectLater(
        pay(planId, fee: usd(60)),
        throwsA(isA<RateUnavailableException>()),
      );
      expect(await paid(planId), 0);
      expect(await live(), isEmpty);
    });

    test('a fee needs a foreign Account, and External has none', () async {
      final planId = await plan();
      await expectLater(
        pay(planId, account: visa, fee: egp(5)),
        throwsArgumentError,
      );
      await expectLater(
        plans().payInstallment(
          planId: planId,
          index: 0,
          amount: egp(100000),
          accountId: null,
          paidDate: today,
          fee: egp(5),
        ),
        throwsArgumentError,
      );
      expect(await paid(planId), 0);
    });

    test('editing, deleting and restoring the payment keep the plan in '
        'step', () async {
      final planId = await plan();
      final id = await pay(planId, conversion: typed('0.02', 'USD'));
      await entries().update(id, amount: egp(50000));
      expect(await paid(planId), 50000);
      expect((await entry(id)).legs.single.amount, usd(-1000));
      // A new rate changes the Account, never what the plan was paid.
      await entries().update(id, conversion: typed('0.03', 'USD'));
      expect(await paid(planId), 50000);
      expect((await entry(id)).legs.single.amount, usd(-1500));
      // Another field leaves both alone.
      await entries().update(id, title: 'Laptop, half');
      expect(await paid(planId), 50000);
      await entries().delete(id);
      expect(await paid(planId), 0);
      await entries().restore(id);
      expect(await paid(planId), 50000);
    });

    test('a plan\'s fee paid from a USD Account does the same', () async {
      final planId = await plan();
      final feeId = await plans().addFee(
        planId: planId,
        kind: FeeKind.admin,
        label: 'Admin',
        amount: egp(20000),
        timing: PaymentTiming.upfront,
      );
      await plans().payFee(
        planId: planId,
        feeId: feeId,
        index: 0,
        amount: egp(20000),
        accountId: usdBank,
        paidDate: today,
        conversion: typed('0.02', 'USD'),
        fee: usd(10),
        feeTitle: 'Foreign transaction fee',
      );
      expect(await balance(usdBank), usd(99590));
      final all = await live();
      expect(all.map((e) => e.original), containsAll([egp(20000), null]));
      final payment = (await c
              .read(databaseProvider)
              .select(c.read(databaseProvider).installmentFeePayments)
              .get())
          .single;
      expect((payment.amount, payment.currency), (20000, 'EGP'));
      // An edit of the Entry follows in the plan's currency.
      final id = all.firstWhere((e) => e.original != null).id;
      await entries().update(id, amount: egp(10000));
      final after = (await c
              .read(databaseProvider)
              .select(c.read(databaseProvider).installmentFeePayments)
              .get())
          .single;
      expect(after.amount, 10000);
      expect((await read(planId)).id, planId);
    });
  });

  test('a charge confirmed for another day takes that day\'s rate (#132)', () async {
    await plans().addPlan(
      name: 'Course',
      principal: usd(60000),
      rateBp: 500,
      method: FinancingMethod.upfrontCommission,
      rateBasis: RateBasis.oneTime,
      months: 6,
      firstDue: CalendarDay(2027, 1, 1),
      accountId: usdBank,
      policy: SchedulePolicy.nbe(requestDate: CalendarDay(2026, 12, 1)),
    );
    final waiting = (await entries().watchPending().first).single;
    expect(waiting.paidDate, CalendarDay(2026, 12, 1));
    rates.rates['USD>EGP'] = '50';
    rates.calls.clear();
    await entries().confirm(waiting.id, paidDate: CalendarDay(2026, 12, 7));
    final paid = (await entries().watchEntries().first).single;
    expect(paid.paidDate, CalendarDay(2026, 12, 7));
    expect(paid.dayRate!.rate, Rate.tryParse('50'));
    expect(rates.calls, contains('USD>EGP@2026-12-07'));
    expect(
      (await plans().watchFeePayments().first).single.paidDate,
      CalendarDay(2026, 12, 7),
    );
    await expectLater(
      entries().update(paid.id, paidDate: CalendarDay(2026, 11, 30)),
      throwsArgumentError,
    );
  });

  test('only a plan\'s charge is confirmed for another day (#132)', () async {
    final id = await entries().logPendingExpense(
      title: 'Lunch',
      accountId: visa,
      amount: egp(5000),
      categoryId: food,
      paidDate: today,
    );
    await expectLater(
      entries().confirm(id, paidDate: today.plusDays(-1)),
      throwsArgumentError,
    );
  });

  test('the fee on a foreign purchase is an upfront fee of its plan, or no '
      'plan is made', () async {
    final plans = c.read(installmentsRepositoryProvider);
    Future<String> buy(Money fee) => plans.addPlan(
      name: 'Phone',
      principal: egp(4940000),
      rateBp: 0,
      method: FinancingMethod.flat,
      months: 12,
      firstDue: CalendarDay(2027, 1, 1),
      accountId: visa,
      purchase: usd(100000),
      purchaseDate: today,
      exchangeRate: ExchangeRateSnapshot(
        rate: Rate.tryParse('49.4')!,
        kind: RateKind.manual,
        effectiveDate: today,
        recordedDate: today,
      ),
      foreignFee: fee,
      foreignFeeLabel: 'Foreign transaction fee',
    );
    await expectLater(buy(usd(100)), throwsArgumentError);
    await expectLater(buy(egp(0)), throwsArgumentError);
    expect(await plans.watchPlans().first, isEmpty);
    final id = await buy(egp(148200));
    final fee = (await plans.watchFees().first).single;
    expect(fee.planId, id);
    expect(fee.amount, egp(148200));
    expect(fee.timing, PaymentTiming.upfront);
  });
}
