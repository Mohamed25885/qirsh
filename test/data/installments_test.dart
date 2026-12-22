import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/entries_repository.dart';
import 'package:qirsh/data/installments_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry.dart';
import 'package:qirsh/domain/entry_item.dart';
import 'package:qirsh/domain/exchange_rate_snapshot.dart';
import 'package:qirsh/domain/installment.dart';
import 'package:qirsh/domain/installment_plan.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/obligation.dart';
import 'package:qirsh/domain/rate.dart';
import 'package:qirsh/features/installments/installments_providers.dart';

import '../helpers.dart';

Money egp(int minor) => Money(minor, 'EGP');
CalendarDay d(int y, int m, int day) => CalendarDay(y, m, day);

void main() {
  late ProviderContainer c;
  late FakeClock clock;
  late String visa, cib;

  setUp(() async {
    clock = FakeClock()..now = DateTime(2026, 10, 20, 9);
    c = makeContainer(clock: clock);
    await c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP');
    final accounts = c.read(accountsRepositoryProvider);
    cib = await accounts.createBankAccount(
      name: 'CIB',
      currency: 'EGP',
      openingBalance: egp(10000000),
    );
    visa = await accounts.createCreditCard(
      name: 'Visa',
      terms: CreditCardTerms(
        limit: egp(5000000),
        statementDay: 5,
        dueDay: 20,
        last4: '4521',
      ),
    );
  });

  InstallmentsRepository plans() => c.read(installmentsRepositoryProvider);
  EntriesRepository entries() => c.read(entriesRepositoryProvider);

  Future<String> laptop({CalendarDay? firstDue, int months = 12}) =>
      plans().addPlan(
        name: 'Laptop · Valu',
        principal: egp(3600000),
        rateBp: 1800,
        method: FinancingMethod.flat,
        months: months,
        firstDue: firstDue ?? d(2026, 10, 25),
        accountId: visa,
      );

  Future<List<EntryItem>> pending() =>
      c.read(entriesRepositoryProvider).watchPending().first;
  Future<List<EntryItem>> live() =>
      c.read(entriesRepositoryProvider).watchEntries().first;
  Future<Money> balance(String id) async => (await latest(
    c,
    balancesProvider.future,
  )).firstWhere((b) => b.account.id == id).balance;

  test('a plan is saved with its terms and makes no Entry by itself', () async {
    final id = await laptop();
    final plan = (await plans().watchPlans().first).single;
    expect(plan.id, id);
    expect(plan.name, 'Laptop · Valu');
    expect(plan.principal, egp(3600000));
    expect(plan.rateBp, 1800);
    expect(plan.method, FinancingMethod.flat);
    expect(plan.months, 12);
    expect(plan.firstDue, d(2026, 10, 25));
    expect(plan.accountId, visa);
    expect(await pending(), isEmpty);
    expect(await live(), isEmpty);
    expect(await balance(visa), egp(0));
  });

  test('impossible plans are refused and nothing is saved', () async {
    Future<String> attempt({
      String name = 'Laptop',
      Money? principal,
      int rateBp = 1800,
      int months = 12,
      String? accountId,
    }) => plans().addPlan(
      name: name,
      principal: principal ?? egp(3600000),
      rateBp: rateBp,
      method: FinancingMethod.flat,
      months: months,
      firstDue: d(2026, 10, 25),
      accountId: accountId ?? visa,
    );
    await expectLater(attempt(name: '  '), throwsArgumentError);
    await expectLater(attempt(principal: egp(0)), throwsArgumentError);
    await expectLater(attempt(rateBp: 40001), throwsArgumentError);
    await expectLater(attempt(rateBp: -1), throwsArgumentError);
    await expectLater(attempt(months: 0), throwsArgumentError);
    await expectLater(attempt(accountId: 'nope'), throwsArgumentError);
    // The principal is in the charged Account's currency.
    final usd = await c
        .read(accountsRepositoryProvider)
        .createBankAccount(name: 'USD', currency: 'USD');
    await expectLater(
      attempt(accountId: usd),
      throwsArgumentError,
    );
    expect(await plans().watchPlans().first, isEmpty);
  });

  ExchangeRateSnapshot snapshot(String rate, {RateKind kind = RateKind.manual}) =>
      ExchangeRateSnapshot(
        rate: Rate.tryParse(rate)!,
        kind: kind,
        effectiveDate: d(2026, 2, 5),
        recordedDate: d(2026, 2, 5),
      );

  Future<String> crossCurrency({ExchangeRateSnapshot? rate}) => plans().addPlan(
    name: 'Phone',
    principal: egp(502500),
    rateBp: 0,
    method: FinancingMethod.flat,
    months: 6,
    firstDue: d(2026, 3, 1),
    accountId: visa,
    purchase: Money(10000, 'USD'),
    purchaseDate: d(2026, 2, 5),
    exchangeRate: rate ?? snapshot('50.25'),
  );

  test('a same-currency plan has no purchase and no rate snapshot', () async {
    await laptop();
    final plan = (await plans().watchPlans().first).single;
    expect(plan.isCrossCurrency, isFalse);
    expect(plan.purchase, isNull);
    expect(plan.purchaseDate, isNull);
    expect(plan.exchangeRate, isNull);
  });

  test('a cross-currency plan keeps the purchase, the rate snapshot and the '
      'dates, and repays in the repayment currency', () async {
    final id = await crossCurrency(
      rate: snapshot('50.25', kind: RateKind.fetched),
    );
    final plan = (await plans().watchPlans().first).single;
    expect(plan.id, id);
    expect(plan.isCrossCurrency, isTrue);
    expect(plan.purchase, Money(10000, 'USD'));
    expect(plan.purchaseCurrency, 'USD');
    expect(plan.purchaseDate, d(2026, 2, 5));
    expect(plan.exchangeRate, isNotNull);
    expect(plan.exchangeRate!.rate, Rate.tryParse('50.25'));
    expect(plan.exchangeRate!.kind, RateKind.fetched);
    expect(plan.exchangeRate!.effectiveDate, d(2026, 2, 5));
    expect(plan.exchangeRate!.recordedDate, d(2026, 2, 5));
    // The schedule is always in the repayment currency.
    expect(plan.currency, 'EGP');
    expect(plan.schedule.total.currency, 'EGP');
  });

  test('a plan read back keeps its own snapshot, and the rate never moves',
      () async {
    await crossCurrency(rate: snapshot('50.25'));
    // Reading the plan again re-derives nothing: it returns the stored rate.
    final first = (await plans().watchPlans().first).single;
    final second = (await plans().watchPlans().first).single;
    expect(first.exchangeRate, second.exchangeRate);
    expect(second.exchangeRate!.rate, Rate.tryParse('50.25'));
    // The snapshot converts with its own rate, not any current one.
    expect(
      second.exchangeRate!.convert(second.purchase!, second.currency),
      egp(502500),
    );
  });

  test('two plans on different rate days keep their own rates', () async {
    await crossCurrency(
      rate: ExchangeRateSnapshot(
        rate: Rate.tryParse('50.25')!,
        kind: RateKind.manual,
        effectiveDate: d(2026, 2, 5),
        recordedDate: d(2026, 2, 5),
      ),
    );
    await plans().addPlan(
      name: 'Tablet',
      principal: egp(482000),
      rateBp: 0,
      method: FinancingMethod.flat,
      months: 6,
      firstDue: d(2026, 4, 1),
      accountId: visa,
      purchase: Money(10000, 'USD'),
      purchaseDate: d(2026, 3, 10),
      exchangeRate: ExchangeRateSnapshot(
        rate: Rate.tryParse('48.20')!,
        kind: RateKind.manual,
        effectiveDate: d(2026, 3, 10),
        recordedDate: d(2026, 3, 10),
      ),
    );
    final byDay = {
      for (final p in await plans().watchPlans().first)
        p.exchangeRate!.effectiveDate: p.exchangeRate!.rate,
    };
    expect(byDay[d(2026, 2, 5)], Rate.tryParse('50.25'));
    expect(byDay[d(2026, 3, 10)], Rate.tryParse('48.20'));
  });

  test('a manually typed rate is stored and read back as manual', () async {
    await crossCurrency(rate: snapshot('50.25', kind: RateKind.manual));
    final plan = (await plans().watchPlans().first).single;
    expect(plan.exchangeRate!.kind, RateKind.manual);
  });

  test('a plan saved with the NBE policy reads back with its policy and posts '
      'the commission and the first principal as the spec requires', () async {
    await plans().addPlan(
      name: 'Laptop',
      principal: egp(89500),
      rateBp: 845,
      method: FinancingMethod.upfrontCommission,
      months: 6,
      firstDue: d(2026, 3, 1),
      accountId: visa,
      policy: SchedulePolicy.nbe(requestDate: d(2026, 2, 5)),
    );
    final plan = (await plans().watchPlans().first).single;
    expect(plan.policy.kind, SchedulePolicyKind.nbe);
    expect(plan.policy.requestDate, d(2026, 2, 5));
    // Visa's due day is the 20th.
    final obligations = planObligations(plan: plan, cardDueDay: 20);
    final commission = obligations.firstWhere(
      (o) => o.kind == ObligationKind.commission,
    );
    expect(commission.amount, egp(7563));
    expect(commission.postingDate, d(2026, 2, 5));
    expect(commission.policyDueDate, d(2026, 3, 20));
    final first = obligations.firstWhere(
      (o) => o.kind == ObligationKind.principal,
    );
    expect(first.postingDate, d(2026, 3, 1));
    expect(first.policyDueDate, d(2026, 4, 20));
  });

  test('a plan saved without a policy is simple and its obligations follow '
      'the firstDue schedule', () async {
    final id = await laptop();
    final plan = (await plans().watchPlans().first).single;
    expect(plan.policy.kind, SchedulePolicyKind.simple);
    final obligations = planObligations(plan: plan, cardDueDay: 20);
    expect(obligations, hasLength(12));
    expect(obligations.first.postingDate, d(2026, 10, 25));
    expect(obligations.first.policyDueDate, d(2026, 10, 25));
    expect(
      obligations.any((o) => o.kind == ObligationKind.commission),
      isFalse,
    );
    // The Installments' own Entries are unaffected by the obligations.
    expect(await plans().generateDue(d(2026, 10, 25)), 1);
    expect((await pending()).single.installmentPlanId, id);
  });

  test('a card owes its confirmed balance plus the plan obligations still '
      'outstanding, each once', () async {
    final id = await plans().addPlan(
      name: 'Laptop',
      principal: egp(89500),
      rateBp: 845,
      method: FinancingMethod.upfrontCommission,
      months: 6,
      firstDue: d(2026, 3, 1),
      accountId: visa,
      policy: SchedulePolicy.nbe(requestDate: d(2026, 2, 5)),
    );
    final plan = (await plans().watchPlans().first).single;
    // The card itself is at zero; only the plan's obligations are owed.
    final card = (await latest(c, balancesProvider.future)).firstWhere(
      (b) => b.account.id == visa,
    );
    expect(card.balance, egp(0));
    final obligations = planObligations(plan: plan, cardDueDay: 20);
    final debt = cardDebt(card.balance, obligations);
    // Principal 895.00 + commission 75.63 = 970.63, all outstanding.
    expect(debt.confirmedOwed, egp(0));
    expect(debt.outstanding, egp(97063));
    expect(debt.total, egp(97063));
    // A Pending projection is not an obligation and is never counted here.
    await plans().generateDue(d(2026, 12, 31));
    expect((await pending()), isNotEmpty);
    expect(cardDebt(card.balance, obligations).total, egp(97063));
    expect(id, isNotEmpty);
  });

  test('a cross-currency plan needs a rate, and a same-currency one takes '
      'none', () async {
    // A purchase with no rate.
    await expectLater(
      plans().addPlan(
        name: 'Phone',
        principal: egp(502500),
        rateBp: 0,
        method: FinancingMethod.flat,
        months: 6,
        firstDue: d(2026, 3, 1),
        accountId: visa,
        purchase: Money(10000, 'USD'),
        purchaseDate: d(2026, 2, 5),
      ),
      throwsArgumentError,
    );
    // A purchase with no purchase date.
    await expectLater(
      plans().addPlan(
        name: 'Phone',
        principal: egp(502500),
        rateBp: 0,
        method: FinancingMethod.flat,
        months: 6,
        firstDue: d(2026, 3, 1),
        accountId: visa,
        purchase: Money(10000, 'USD'),
        exchangeRate: snapshot('50.25'),
      ),
      throwsArgumentError,
    );
    // A "purchase" in the repayment currency is not cross-currency.
    await expectLater(
      plans().addPlan(
        name: 'Phone',
        principal: egp(502500),
        rateBp: 0,
        method: FinancingMethod.flat,
        months: 6,
        firstDue: d(2026, 3, 1),
        accountId: visa,
        purchase: egp(502500),
        purchaseDate: d(2026, 2, 5),
        exchangeRate: snapshot('50.25'),
      ),
      throwsArgumentError,
    );
    expect(await plans().watchPlans().first, isEmpty);
  });

  test('Installments become Pending on their due dates, once each, with the '
      'fixed id', () async {
    final id = await laptop();
    // Nothing is due on the day the plan is made.
    expect(await plans().generateDue(d(2026, 10, 24)), 0);
    expect(await pending(), isEmpty);
    // The first one is due on the 25th.
    expect(await plans().generateDue(d(2026, 10, 25)), 1);
    var p = await pending();
    expect(p, hasLength(1));
    expect(p.single.type, EntryType.installment);
    expect(p.single.title, 'Laptop · Valu');
    expect(p.single.paidDate, d(2026, 10, 25));
    expect(p.single.amount, egp(354000));
    expect(p.single.installmentPlanId, id);
    expect(p.single.installmentIndex, 0);
    expect(p.single.legs.single.accountId, visa);
    // Running again makes nothing new.
    expect(await plans().generateDue(d(2026, 10, 25)), 0);
    expect(await plans().generateDue(d(2026, 12, 25)), 2);
    p = await pending();
    expect(p.map((e) => e.installmentIndex).toSet(), {0, 1, 2});
    expect(p.map((e) => e.paidDate), contains(d(2026, 12, 25)));
    // Nothing counts toward a balance until it is confirmed.
    expect(await balance(visa), egp(0));
    // After months closed, every missed one appears once.
    expect(await plans().generateDue(d(2027, 9, 30)), 9);
    expect(await pending(), hasLength(12));
  });

  test('a Pending Installment counts for nothing; confirming it pays that '
      'Installment from the charged Account', () async {
    final id = await laptop();
    await plans().generateDue(d(2026, 10, 25));
    final p = (await pending()).single;
    // Confirm from the Inbox.
    await entries().confirm(p.id);
    expect(await pending(), isEmpty);
    expect(await balance(visa), egp(-354000));
    final payments = await plans().watchPayments().first;
    expect(payments, hasLength(1));
    expect(payments.single.planId, id);
    expect(payments.single.installmentIndex, 0);
    expect(payments.single.amount, egp(354000));
    expect(payments.single.accountId, visa);
    expect(payments.single.entryId, p.id);
    final plan = (await plans().watchPlans().first).single;
    final lines = installmentLines(plan, payments);
    expect(lines[0].state, InstallmentState.paid);
    expect(lines[1].state, InstallmentState.scheduled);
    expect(installmentPlanOwed(plan, payments), egp(4248000 - 354000));
    expect(installmentsLeft(plan, payments), 11);
    // The paid one is never made again.
    expect(await plans().generateDue(d(2026, 10, 26)), 0);
  });

  test('an Installment confirmed for another day is paid on that day, never '
      'before the plan started (#132)', () async {
    await plans().addPlan(
      name: 'Laptop',
      principal: egp(3600000),
      rateBp: 0,
      method: FinancingMethod.flat,
      months: 12,
      firstDue: d(2026, 10, 5),
      accountId: visa,
      policy: SchedulePolicy(
        kind: SchedulePolicyKind.simple,
        requestDate: d(2026, 9, 5),
      ),
    );
    final p = (await pending()).single;
    expect(p.paidDate, d(2026, 10, 5));
    await expectLater(
      entries().confirm(p.id, paidDate: d(2026, 9, 4)),
      throwsArgumentError,
    );
    expect(await pending(), hasLength(1));
    await entries().confirm(p.id, paidDate: d(2026, 10, 8));
    final entry = (await entries().watchEntries().first).single;
    expect(entry.paidDate, d(2026, 10, 8));
    expect(
      (await plans().watchPayments().first).single.paidDate,
      d(2026, 10, 8),
    );
    // An edit keeps to the same rule.
    await expectLater(
      entries().update(entry.id, paidDate: d(2026, 9, 4)),
      throwsArgumentError,
    );
    await entries().update(entry.id, paidDate: d(2026, 10, 9));
    expect(
      (await plans().watchPayments().first).single.paidDate,
      d(2026, 10, 9),
    );
    // Its due date is still settled: it is never made again.
    expect(await plans().generateDue(d(2026, 10, 20)), 0);
  });

  test('a partial payment from another Account leaves the rest owed and '
      'Pending for its due date', () async {
    final id = await laptop();
    await plans().generateDue(d(2026, 12, 25));
    // 25 Dec is due: its Pending Entry is there, EGP 3,540.
    final dec = (await pending()).firstWhere((e) => e.installmentIndex == 2);
    expect(dec.amount, egp(354000));
    await plans().payInstallment(
      planId: id,
      index: 2,
      amount: egp(200000),
      accountId: cib,
      paidDate: d(2026, 12, 25),
    );
    // Money left CIB, not the card.
    expect(await balance(cib), egp(10000000 - 200000));
    expect(await balance(visa), egp(0));
    // The Pending Entry stays, now for what is left, still on the card.
    final stillPending = (await pending()).firstWhere(
      (e) => e.installmentIndex == 2,
    );
    expect(stillPending.id, dec.id);
    expect(stillPending.amount, egp(154000));
    expect(stillPending.legs.single.accountId, visa);
    final plan = (await plans().watchPlans().first).single;
    final payments = await plans().watchPayments().first;
    final line = installmentLines(plan, payments)[2];
    expect(line.state, InstallmentState.partial);
    expect(line.paid, egp(200000));
    expect(line.remaining, egp(154000));
    expect(installmentPlanOwed(plan, payments), egp(4248000 - 200000));
    // Paying more than is left is refused.
    await expectLater(
      plans().payInstallment(
        planId: id,
        index: 2,
        amount: egp(154001),
        accountId: cib,
        paidDate: d(2026, 12, 26),
      ),
      throwsArgumentError,
    );
  });

  test('paying the rest clears the Pending Entry and pays from the Account '
      'picked', () async {
    final id = await laptop();
    await plans().generateDue(d(2026, 10, 25));
    await plans().payInstallment(
      planId: id,
      index: 0,
      amount: egp(200000),
      accountId: cib,
      paidDate: d(2026, 10, 25),
    );
    final rest = (await pending()).single;
    expect(rest.amount, egp(154000));
    await plans().payInstallment(
      planId: id,
      index: 0,
      amount: egp(154000),
      accountId: cib,
      paidDate: d(2026, 10, 26),
    );
    expect(await pending(), isEmpty);
    expect(await balance(cib), egp(10000000 - 354000));
    expect(await balance(visa), egp(0));
    final plan = (await plans().watchPlans().first).single;
    final payments = await plans().watchPayments().first;
    final line = installmentLines(plan, payments)[0];
    expect(line.state, InstallmentState.paid);
    // Two Confirmed payments; the fixed-id Entry was the one that finished it.
    expect(line.paid, egp(354000));
    final liveEntries = await live();
    expect(liveEntries.where((e) => e.type == EntryType.installment), hasLength(2));
    // The next two Installments come due; the paid one is never made again.
    expect(await plans().generateDue(d(2026, 12, 31)), 2);
    expect(
      (await pending()).map((e) => e.installmentIndex),
      isNot(contains(0)),
    );
  });

  test('a payment from External moves no Account but still settles the '
      'Installment', () async {
    final id = await laptop();
    await plans().payInstallment(
      planId: id,
      index: 0,
      amount: egp(354000),
      accountId: null,
      paidDate: d(2026, 10, 24),
    );
    expect(await balance(visa), egp(0));
    expect(await balance(cib), egp(10000000));
    final plan = (await plans().watchPlans().first).single;
    final payments = await plans().watchPayments().first;
    expect(payments.single.accountId, isNull);
    expect(payments.single.entryId, isNull);
    expect(installmentLines(plan, payments)[0].state, InstallmentState.paid);
    // No Account moved, so no Entry was recorded for it.
    expect(await live(), isEmpty);
    // Its due date comes: no Pending Entry is made for the paid one.
    expect(await plans().generateDue(d(2026, 10, 25)), 0);
    expect(await pending(), isEmpty);
  });

  test('what the user owes is the remaining Installment debt, and it drops '
      'as payments are made', () async {
    final id = await laptop();
    final empty = await plans().watchPayments().first;
    expect(empty, isEmpty);
    final plan = (await plans().watchPlans().first).single;
    expect(installmentPlanOwed(plan, empty), egp(4248000));
    expect(installmentsLeft(plan, empty), 12);
    await plans().payInstallment(
      planId: id,
      index: 0,
      amount: egp(354000),
      accountId: cib,
      paidDate: d(2026, 10, 25),
    );
    final after = await plans().watchPayments().first;
    expect(installmentPlanOwed(plan, after), egp(4248000 - 354000));
    expect(installmentsLeft(plan, after), 11);
    final sub = c.listen(plansOwedProvider, (_, _) {});
    addTearDown(sub.close);
    await pumpEventQueue();
    expect(sub.read(), {id: egp(4248000 - 354000)});
  });

  test('a payment Entry deleted brings the Installment back to owed; '
      'restoring pays it again', () async {
    final _ = await laptop();
    await plans().generateDue(d(2026, 10, 25));
    final p = (await pending()).single;
    await entries().confirm(p.id);
    expect(await balance(visa), egp(-354000));
    var plan = (await plans().watchPlans().first).single;
    var payments = await plans().watchPayments().first;
    expect(installmentLines(plan, payments)[0].state, InstallmentState.paid);

    await entries().delete(p.id);
    expect(await balance(visa), egp(0));
    plan = (await plans().watchPlans().first).single;
    payments = await plans().watchPayments().first;
    expect(installmentLines(plan, payments)[0].state, InstallmentState.scheduled);
    expect(installmentPlanOwed(plan, payments), egp(4248000));

    expect(await entries().restore(p.id), isTrue);
    expect(await balance(visa), egp(-354000));
    plan = (await plans().watchPlans().first).single;
    payments = await plans().watchPayments().first;
    expect(installmentLines(plan, payments)[0].state, InstallmentState.paid);
  });

  test('editing a payment Entry keeps its payment in step', () async {
    final id = await laptop();
    await plans().payInstallment(
      planId: id,
      index: 0,
      amount: egp(354000),
      accountId: cib,
      paidDate: d(2026, 10, 25),
    );
    final e = (await live()).single;
    clock.now = DateTime(2026, 10, 26, 9);
    await entries().update(
      e.id,
      amount: egp(300000),
      accountId: visa,
      paidDate: d(2026, 10, 26),
    );
    final plan = (await plans().watchPlans().first).single;
    final payments = await plans().watchPayments().first;
    expect(payments.single.amount, egp(300000));
    expect(payments.single.accountId, visa);
    expect(payments.single.paidDate, d(2026, 10, 26));
    expect(installmentLines(plan, payments)[0].state, InstallmentState.partial);
    expect(await balance(visa), egp(-300000));
    expect(await balance(cib), egp(10000000));
    // The rest is still owed, so its Pending Entry comes back for its day.
    await pumpEventQueue();
    final pendingNow = await pending();
    expect(pendingNow.single.installmentIndex, 0);
    expect(pendingNow.single.amount, egp(54000));
  });

  test('deleting a plan stops its Pending Installments and keeps its '
      'history', () async {
    final id = await laptop();
    await plans().generateDue(d(2026, 12, 25));
    await plans().deletePlan(id);
    expect(await plans().watchPlans().first, isEmpty);
    expect(await pending(), isEmpty);
    // Its payments (none yet) and Confirmed Entries would stay.
    expect(await plans().generateDue(d(2027, 3, 25)), 0);
  });

  test('editing a payment confirmed in the Inbox keeps the money it moved',
      () async {
    final id = await laptop();
    await plans().generateDue(d(2026, 10, 25));
    final entry = (await pending()).single.id;
    await entries().confirm(entry);
    await entries().update(entry, amount: egp(300000));
    expect(await balance(visa), egp(-300000));
    final plan = (await plans().watchPlans().first).single;
    final line = installmentLines(plan, await plans().watchPayments().first)[0];
    expect(line.remaining, egp(54000));
    // The rest is still payable from the plan.
    await plans().payInstallment(
      planId: id,
      index: 0,
      amount: egp(54000),
      accountId: visa,
      paidDate: d(2026, 10, 26),
    );
    expect(await balance(visa), egp(-354000));
  });
}
