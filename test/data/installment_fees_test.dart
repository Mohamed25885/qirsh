import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/entries_repository.dart';
import 'package:qirsh/data/installments_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/data/tables.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry.dart';
import 'package:qirsh/domain/entry_item.dart';
import 'package:qirsh/domain/installment.dart';
import 'package:qirsh/domain/installment_fee.dart';
import 'package:qirsh/domain/installment_plan.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/obligation.dart';
import 'package:qirsh/domain/recurrence.dart';

import '../helpers.dart';

Money egp(int minor) => Money(minor, 'EGP');
CalendarDay d(int y, int m, int day) => CalendarDay(y, m, day);

void main() {
  late ProviderContainer c;
  late FakeClock clock;
  late String visa;

  setUp(() async {
    clock = FakeClock()..now = DateTime(2026, 2, 5, 9);
    c = makeContainer(clock: clock);
    await c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP');
    final accounts = c.read(accountsRepositoryProvider);
    visa = await accounts.createCreditCard(
      name: 'Visa',
      terms: CreditCardTerms(
        limit: egp(5000000),
        statementDay: 5,
        dueDay: 25,
        last4: '4521',
      ),
    );
  });

  InstallmentsRepository plans() => c.read(installmentsRepositoryProvider);

  Future<String> planWithFee({FeeKind kind = FeeKind.processing}) async {
    final planId = await plans().addPlan(
      name: 'Laptop',
      principal: egp(89500),
      rateBp: 845,
      // financedCommission keeps the commission inside the installments, so
      // the explicit fee below is the only fee obligation (ADR 0038).
      method: FinancingMethod.financedCommission,
      months: 6,
      firstDue: d(2026, 3, 1),
      accountId: visa,
      policy: SchedulePolicy.nbe(requestDate: d(2026, 2, 5)),
    );
    await plans().addFee(
      planId: planId,
      kind: kind,
      label: kind == FeeKind.commission ? 'commission' : 'processing',
      amount: egp(5000),
      timing: PaymentTiming.upfront,
    );
    return planId;
  }

  Future<List<EntryItem>> pending() =>
      c.read(entriesRepositoryProvider).watchPending().first;
  Future<List<EntryItem>> live() =>
      c.read(entriesRepositoryProvider).watchEntries().first;
  Future<Money> balance(String id) async => (await latest(
    c,
    balancesProvider.future,
  )).firstWhere((b) => b.account.id == id).balance;

  test('a fee is stored with its kind, amount, timing and recurrence',
      () async {
    final planId = await planWithFee();
    final fee = (await plans().watchFees().first).single;
    expect(fee.planId, planId);
    expect(fee.kind, FeeKind.processing);
    expect(fee.label, 'processing');
    expect(fee.amount, egp(5000));
    expect(fee.timing, PaymentTiming.upfront);
    expect(fee.recurrence, isNull);
  });

  test('a recurring fee needs a recurrence', () async {
    final planId = await plans().addPlan(
      name: 'Laptop',
      principal: egp(89500),
      rateBp: 845,
      method: FinancingMethod.upfrontCommission,
      months: 6,
      firstDue: d(2026, 3, 1),
      accountId: visa,
      policy: SchedulePolicy.nbe(requestDate: d(2026, 2, 5)),
    );
    await expectLater(
      plans().addFee(
        planId: planId,
        kind: FeeKind.insurance,
        label: 'insurance',
        amount: egp(3000),
        timing: PaymentTiming.recurring,
      ),
      throwsArgumentError,
    );
    await plans().addFee(
      planId: planId,
      kind: FeeKind.insurance,
      label: 'insurance',
      amount: egp(3000),
      timing: PaymentTiming.recurring,
      recurrence: const Recurrence(RecurrenceUnit.months),
    );
    expect((await plans().watchFees().first).single.recurrence!.unit,
        RecurrenceUnit.months);
  });

  test('posting a fee makes a Pending projection that counts toward nothing '
      'and makes no Leg on the Account', () async {
    await planWithFee();
    // Before the fee posts (the request month is February).
    expect(await plans().generateFeeDue(d(2026, 1, 31)), 0);
    expect(await pending(), isEmpty);
    expect(await balance(visa), egp(0));
    // The fee is posted on the request date.
    expect(await plans().generateFeeDue(d(2026, 2, 5)), 1);
    final p = await pending();
    expect(p, hasLength(1));
    expect(p.single.type, EntryType.expense);
    expect(p.single.title, 'Laptop · processing');
    expect(p.single.amount, egp(5000));
    // A projection counts toward nothing: the Account is untouched.
    expect(await balance(visa), egp(0));
    // Running again makes nothing new.
    expect(await plans().generateFeeDue(d(2026, 2, 5)), 0);
    expect(await pending(), hasLength(1));
  });

  test('paying a fee from an Account records one Confirmed expense in the '
      'Fees Category and moves the balance once', () async {
    await planWithFee();
    await plans().generateFeeDue(d(2026, 2, 5));
    final projection = (await pending()).single;
    await plans().payFee(
      planId: (await plans().watchFees().first).single.planId,
      feeId: (await plans().watchFees().first).single.id,
      index: 0,
      amount: egp(5000),
      accountId: visa,
      paidDate: d(2026, 2, 20),
    );
    // The projection is gone and one Confirmed expense is in its place.
    expect(await pending(), isEmpty);
    final payments = await plans().watchFeePayments().first;
    expect(payments, hasLength(1));
    expect(payments.single.amount, egp(5000));
    expect(payments.single.accountId, visa);
    expect(payments.single.entryId, isNotNull);
    // The confirmed expense is in the Fees Category, titled as required.
    final expense = (await live()).firstWhere(
      (e) => e.id == payments.single.entryId,
    );
    expect(expense.type, EntryType.expense);
    expect(expense.categoryId, stableId('category/fees'));
    // The balance moved exactly once.
    expect(await balance(visa), egp(-5000));
    // Discarding the projection did not leave a second Entry.
    expect(projection.id, isNot(payments.single.entryId));
  });

  test('paying a fee from External records a payment row and no Entry',
      () async {
    await planWithFee();
    await plans().generateFeeDue(d(2026, 2, 5));
    await plans().payFee(
      planId: (await plans().watchFees().first).single.planId,
      feeId: (await plans().watchFees().first).single.id,
      index: 0,
      amount: egp(5000),
      accountId: null,
      paidDate: d(2026, 2, 20),
    );
    final payments = await plans().watchFeePayments().first;
    expect(payments, hasLength(1));
    expect(payments.single.accountId, isNull);
    expect(payments.single.entryId, isNull);
    // Nothing moved in the ledger.
    expect(await balance(visa), egp(0));
    expect((await live()).where((e) => e.type == EntryType.expense), isEmpty);
  });

  test('a partial payment reduces the obligation and rewrites the projection '
      'to the remainder, with no duplicate', () async {
    await planWithFee();
    await plans().generateFeeDue(d(2026, 2, 5));
    final feeId = (await plans().watchFees().first).single.id;
    await plans().payFee(
      planId: (await plans().watchFees().first).single.planId,
      feeId: feeId,
      index: 0,
      amount: egp(2000),
      accountId: visa,
      paidDate: d(2026, 2, 20),
    );
    // The projection is still there, rewritten to what is left.
    final p = await pending();
    expect(p, hasLength(1));
    expect(p.single.amount, egp(3000));
    expect(p.single.title, 'Laptop · processing');
    // The plan's obligations show the remainder too.
    final plan = (await plans().watchPlans().first).single;
    final fee = (await plans().watchFees().first).single;
    final obligations = feeObligations(
      plan: plan,
      fees: [fee],
      cardDueDay: 25,
      payments: await plans().watchFeePayments().first,
    );
    expect(obligations.single.remaining, egp(3000));
    expect(obligations.single.paidDate, d(2026, 2, 20));
  });

  test('outstanding commission and outstanding principal are calculable '
      'independently', () async {
    final planId = await plans().addPlan(
      name: 'Laptop',
      principal: egp(89500),
      rateBp: 845,
      method: FinancingMethod.upfrontCommission,
      months: 6,
      firstDue: d(2026, 3, 1),
      accountId: visa,
      policy: SchedulePolicy.nbe(requestDate: d(2026, 2, 5)),
    );
    await plans().addFee(
      planId: planId,
      kind: FeeKind.processing,
      label: 'processing',
      amount: egp(5000),
      timing: PaymentTiming.upfront,
    );
    final plan = (await plans().watchPlans().first).single;
    // The plan's own commission obligation, plus a separate processing fee,
    // plus the principal installments — each calculable on its own.
    final obligations = [
      ...planObligations(plan: plan, cardDueDay: 25),
      ...feeObligations(
        plan: plan,
        fees: await plans().watchFees().first,
        cardDueDay: 25,
      ),
    ];
    Money sum(ObligationKind kind) => Money(
      obligations
          .where((o) => o.kind == kind)
          .fold(0, (s, o) => s + o.remaining.minorUnits),
      'EGP',
    );
    expect(sum(ObligationKind.commission), egp(7563));
    expect(sum(ObligationKind.principal), egp(89500));
    expect(sum(ObligationKind.fee), egp(5000));
  });

  test('the plan\'s own commission posts as a Pending projection in the '
      'request month, and posting never means paid', () async {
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
    // Saving the plan posts what is already due (the clock is 5 February),
    // so the commission is already Pending in the request month.
    final commission = (await pending()).single;
    expect(commission.title, 'Laptop · commission');
    expect(commission.amount, egp(7563));
    // Posting is not paying: the balance is untouched.
    expect(await balance(visa), egp(0));
    // Running the pass again makes nothing new.
    expect(await plans().generateFeeDue(d(2026, 2, 5)), 0);
    expect(await pending(), hasLength(1));
  });

  test('paying the plan\'s own commission from an Account records one '
      'Confirmed Fees expense, and it cannot be paid twice', () async {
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
    await plans().generateFeeDue(d(2026, 2, 5));
    final planId = (await plans().watchPlans().first).single.id;
    await plans().payFee(
      planId: planId,
      feeId: null,
      index: 0,
      amount: egp(7563),
      accountId: visa,
      paidDate: d(2026, 2, 20),
    );
    expect(await pending(), isEmpty);
    expect(await balance(visa), egp(-7563));
    final expenses = (await live())
        .where((e) => e.categoryId == stableId('category/fees'))
        .toList();
    expect(expenses, hasLength(1));
    expect(expenses.single.title, 'Laptop · commission');
    // Paying it again is refused: nothing is left, so no duplicate Entry.
    await expectLater(
      plans().payFee(
        planId: planId,
        feeId: null,
        index: 0,
        amount: egp(7563),
        accountId: visa,
        paidDate: d(2026, 2, 21),
      ),
      throwsArgumentError,
    );
    expect(await balance(visa), egp(-7563));
  });

  test('paying a fee more than is left is refused, so it is never counted '
      'twice', () async {
    await planWithFee();
    await plans().generateFeeDue(d(2026, 2, 5));
    final fee = (await plans().watchFees().first).single;
    await expectLater(
      plans().payFee(
        planId: fee.planId,
        feeId: fee.id,
        index: 0,
        amount: egp(6000),
        accountId: visa,
        paidDate: d(2026, 2, 20),
      ),
      throwsArgumentError,
    );
    expect(await plans().watchFeePayments().first, isEmpty);
    expect(await balance(visa), egp(0));
  });

  // ---- #112: a payment follows its Entry, wherever it was made.

  Future<String> upfront({String? account}) => plans().addPlan(
    name: 'Laptop',
    principal: egp(89500),
    rateBp: 845,
    method: FinancingMethod.upfrontCommission,
    months: 6,
    firstDue: d(2026, 3, 1),
    accountId: account ?? visa,
    policy: SchedulePolicy.nbe(requestDate: d(2026, 2, 5)),
  );
  Future<void> payCommission(String planId, int amount) => plans().payFee(
    planId: planId,
    feeId: null,
    index: 0,
    amount: egp(amount),
    accountId: visa,
    paidDate: d(2026, 2, 20),
  );
  Future<Money> owed() async => installmentPlanOwed(
    (await plans().watchPlans().first).single,
    await plans().watchPayments().first,
    fees: await plans().watchFees().first,
    feePayments: await plans().watchFeePayments().first,
  );

  test('a commission charged to an Account with no due day is still posted '
      'and owed', () async {
    final cash = await c
        .read(accountsRepositoryProvider)
        .createBankAccount(name: 'CIB', currency: 'EGP');
    await upfront(account: cash);
    expect((await pending()).single.amount, egp(7563));
    expect(await owed(), egp(97063));
  });

  test('confirming the commission in the Inbox pays it: it is not owed and '
      'cannot be paid again', () async {
    final planId = await upfront();
    final entries = c.read(entriesRepositoryProvider);
    final id = (await pending()).single.id;
    await entries.confirm(id);
    final payment = (await plans().watchFeePayments().first).single;
    expect(payment.entryId, id);
    expect(payment.feeId, isNull);
    expect(payment.amount, egp(7563));
    expect(payment.accountId, visa);
    expect(await owed(), egp(89500));
    await expectLater(payCommission(planId, 7563), throwsArgumentError);
    expect(await balance(visa), egp(-7563));
  });

  test('confirming a fee in the Inbox pays that fee, not the commission',
      () async {
    await planWithFee(kind: FeeKind.commission);
    await plans().generateFeeDue(d(2026, 2, 5));
    final fee = (await plans().watchFees().first).single;
    await c.read(entriesRepositoryProvider).confirm((await pending()).single.id);
    final payment = (await plans().watchFeePayments().first).single;
    expect(payment.feeId, fee.id);
    expect(payment.occurrenceIndex, 0);
  });

  test('deleting a fee payment Entry makes it owed again, and restoring pays '
      'it again', () async {
    final planId = await upfront();
    final entries = c.read(entriesRepositoryProvider);
    await payCommission(planId, 7563);
    final id = (await plans().watchFeePayments().first).single.entryId!;
    await entries.delete(id);
    expect(await owed(), egp(97063));
    await entries.restore(id);
    expect(await owed(), egp(89500));
  });

  test('editing a fee payment Entry keeps its payment in step', () async {
    final planId = await upfront();
    await payCommission(planId, 2000);
    final id = (await plans().watchFeePayments().first).single.entryId!;
    await c
        .read(entriesRepositoryProvider)
        .update(id, amount: egp(3000), paidDate: d(2026, 2, 21));
    final payment = (await plans().watchFeePayments().first).single;
    expect(payment.amount, egp(3000));
    expect(payment.paidDate, d(2026, 2, 21));
    expect(await owed(), egp(94063));
    expect((await pending()).single.amount, egp(4563));
  });

  test('purging a fee payment Entry removes its payment row', () async {
    final planId = await upfront();
    await payCommission(planId, 7563);
    final entries = c.read(entriesRepositoryProvider);
    await entries.delete(
      (await plans().watchFeePayments().first).single.entryId!,
    );
    clock.now = DateTime(2026, 4, 1, 9);
    await entries.purgeExpired();
    final db = c.read(databaseProvider);
    expect(await db.select(db.installmentFeePayments).get(), isEmpty);
  });

  test('deleting a plan takes its waiting fees out of the Inbox', () async {
    final planId = await upfront();
    await plans().addFee(
      planId: planId,
      kind: FeeKind.processing,
      label: 'processing',
      amount: egp(5000),
      timing: PaymentTiming.upfront,
    );
    await plans().generateFeeDue(d(2026, 2, 5));
    expect(await pending(), hasLength(2));
    await plans().deletePlan(planId);
    expect(await pending(), isEmpty);
  });

  test('restoring a payment whose charge was paid again meanwhile is refused',
      () async {
    final planId = await upfront();
    final entries = c.read(entriesRepositoryProvider);
    await payCommission(planId, 7563);
    final id = (await plans().watchFeePayments().first).single.entryId!;
    await entries.delete(id);
    await payCommission(planId, 7563);
    await expectLater(
      entries.restore(id),
      throwsA(
        isA<RestoreBlockedException>().having(
          (e) => e.reason,
          'reason',
          RestoreBlock.alreadyPaid,
        ),
      ),
    );
    expect(await balance(visa), egp(-7563));
    expect(await owed(), egp(89500));
  });

  test('restoring an Installment payment that was paid again is refused',
      () async {
    final planId = await upfront();
    final entries = c.read(entriesRepositoryProvider);
    final due = (await plans().watchPlans().first).single.schedule.amounts[0];
    Future<void> pay() => plans().payInstallment(
      planId: planId,
      index: 0,
      amount: due,
      accountId: visa,
      paidDate: d(2026, 3, 1),
      today: d(2026, 3, 1),
    );
    await pay();
    final id = (await plans().watchPayments().first).single.entryId!;
    await entries.delete(id);
    await pay();
    await expectLater(
      entries.restore(id),
      throwsA(isA<RestoreBlockedException>()),
    );
    expect(await balance(visa), egp(-due.minorUnits));
  });

  test('a plan whose charged Account was deleted can still be paid from '
      'another', () async {
    final planId = await upfront();
    await plans().addFee(
      planId: planId,
      kind: FeeKind.processing,
      label: 'processing',
      amount: egp(5000),
      timing: PaymentTiming.upfront,
    );
    final bank = await c
        .read(accountsRepositoryProvider)
        .createBankAccount(name: 'CIB', currency: 'EGP');
    await c.read(accountsRepositoryProvider).delete(visa);
    await plans().payFee(
      planId: planId,
      feeId: null,
      index: 0,
      amount: egp(7563),
      accountId: bank,
      paidDate: d(2026, 2, 6),
    );
    await plans().payInstallment(
      planId: planId,
      index: 0,
      amount: egp(100),
      accountId: bank,
      paidDate: d(2026, 3, 2),
      today: d(2026, 3, 2),
    );
    expect(await balance(bank), egp(-7663));
  });
}
