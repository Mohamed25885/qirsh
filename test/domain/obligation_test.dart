import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/installment.dart';
import 'package:qirsh/domain/installment_plan.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/obligation.dart';

Money egp(int minor) => Money(minor, 'EGP');
CalendarDay d(int y, int m, int day) => CalendarDay(y, m, day);

InstallmentPlan plan({
  Money? principal,
  int months = 6,
  int rateBp = 845,
  CalendarDay? firstDue,
  SchedulePolicy? policy,
}) => InstallmentPlan(
  id: 'p',
  name: 'Laptop',
  principal: principal ?? egp(89500),
  rateBp: rateBp,
  method: FinancingMethod.upfrontCommission,
  months: months,
  firstDue: firstDue ?? d(2026, 3, 1),
  accountId: 'visa',
  policy: policy ?? SchedulePolicy.simple,
);

PaymentObligation obligation({
  int amount = 10000,
  CalendarDay? posting,
  CalendarDay? due,
  int grace = 0,
  int paid = 0,
  CalendarDay? paidDate,
  bool cancelled = false,
}) => PaymentObligation(
  kind: ObligationKind.principal,
  index: 0,
  amount: egp(amount),
  postingDate: posting ?? d(2026, 3, 1),
  policyDueDate: due ?? d(2026, 4, 25),
  graceDays: grace,
  paidMinorUnits: paid,
  paidDate: paidDate,
  cancelled: cancelled,
);

void main() {
  group('the NBE preset (data, not an engine branch)', () {
    test('a February request posts the commission in February and the first '
        'principal on 1 March', () {
      final obligations = planObligations(
        plan: plan(policy: SchedulePolicy.nbe(requestDate: d(2026, 2, 5))),
        cardDueDay: 25,
      );
      final commission = obligations.firstWhere(
        (o) => o.kind == ObligationKind.commission,
      );
      // 8.45% of EGP 895 is EGP 75.63, posted the request month.
      expect(commission.amount, egp(7563));
      expect(commission.postingDate, d(2026, 2, 5));
      // Due the card's due day in the following month.
      expect(commission.policyDueDate, d(2026, 3, 25));
      final first = obligations.firstWhere(
        (o) => o.kind == ObligationKind.principal && o.index == 0,
      );
      expect(first.postingDate, d(2026, 3, 1));
      expect(first.policyDueDate, d(2026, 4, 25));
      final second = obligations.firstWhere(
        (o) => o.kind == ObligationKind.principal && o.index == 1,
      );
      expect(second.postingDate, d(2026, 4, 1));
      expect(second.policyDueDate, d(2026, 5, 25));
    });

    test('the card\'s due day decides the day: a 27th card', () {
      final obligations = planObligations(
        plan: plan(policy: SchedulePolicy.nbe(requestDate: d(2026, 2, 5))),
        cardDueDay: 27,
      );
      final commission = obligations.firstWhere(
        (o) => o.kind == ObligationKind.commission,
      );
      expect(commission.policyDueDate, d(2026, 3, 27));
      expect(
        obligations
            .firstWhere((o) => o.kind == ObligationKind.principal)
            .policyDueDate,
        d(2026, 4, 27),
      );
    });

    test('a 31st card due day clamps to a short month', () {
      final obligations = planObligations(
        plan: plan(policy: SchedulePolicy.nbe(requestDate: d(2026, 1, 5))),
        cardDueDay: 31,
      );
      final commission = obligations.firstWhere(
        (o) => o.kind == ObligationKind.commission,
      );
      // February has no 31st: the due day clamps to the 28th.
      expect(commission.policyDueDate, d(2026, 2, 28));
    });

    test('a 31st card due day clamps to 29 February in a leap year', () {
      final obligations = planObligations(
        plan: plan(policy: SchedulePolicy.nbe(requestDate: d(2028, 1, 5))),
        cardDueDay: 31,
      );
      final commission = obligations.firstWhere(
        (o) => o.kind == ObligationKind.commission,
      );
      // 2028 is a leap year: February has a 29th.
      expect(commission.policyDueDate, d(2028, 2, 29));
    });

    test('there is no commission when the rate is zero', () {
      final obligations = planObligations(
        plan: plan(rateBp: 0, policy: SchedulePolicy.simple),
        cardDueDay: null,
      );
      expect(
        obligations.any((o) => o.kind == ObligationKind.commission),
        isFalse,
      );
      expect(obligations, hasLength(6));
    });
  });

  test('a commission is charged with no card due day, and on a simple plan',
      () {
    PaymentObligation commissionOf(InstallmentPlan p) => planObligations(
      plan: p,
      cardDueDay: null,
    ).firstWhere((o) => o.kind == ObligationKind.commission);
    final nbe = commissionOf(
      plan(policy: SchedulePolicy.nbe(requestDate: d(2026, 2, 5))),
    );
    expect(nbe.amount, egp(7563));
    // With no due day it is due when it is posted, like the principal.
    expect(nbe.effectiveDueDate, d(2026, 2, 5));
    expect(commissionOf(plan()).postingDate, d(2026, 3, 1));
  });

  test('payments lower the Installment obligation they were made for', () {
    final o = planObligations(
      plan: plan(),
      cardDueDay: null,
      payments: [
        InstallmentPayment(
          id: 'x',
          planId: 'p',
          installmentIndex: 1,
          amount: egp(14917),
          paidDate: d(2026, 4, 2),
        ),
      ],
    ).where((o) => o.kind == ObligationKind.principal).toList();
    expect(paymentStatus(o[0], d(2026, 4, 5)), PaymentStatus.overdue);
    expect(paymentStatus(o[1], d(2026, 4, 5)), PaymentStatus.paid);
    expect(o[1].paidDate, d(2026, 4, 2));
  });

  group('the True Cost follows the real due months', () {
    test('later due dates make the same commission cheaper a year', () {
      final p = plan(policy: SchedulePolicy.nbe(requestDate: d(2026, 2, 5)));
      // Commission due in month 1, the Installments in months 2 to 7.
      final cost = planTrueCost(p, cardDueDay: 25);
      expect(cost.nominalPercent, 23.4);
      expect(cost.effectivePercent, 26.1);
    });

    test('a simple plan keeps its figures', () {
      const flat = SchedulePolicy.simple;
      final p = InstallmentPlan(
        id: 'p',
        name: 'Laptop',
        principal: egp(3600000),
        rateBp: 1800,
        method: FinancingMethod.flat,
        months: 12,
        firstDue: d(2026, 10, 25),
        accountId: 'visa',
        policy: flat,
      );
      expect(planTrueCost(p, cardDueDay: 25).nominalPercent, 31.7);
      expect(planTrueCost(p, cardDueDay: 25).effectivePercent, 36.8);
    });

    test('a simple plan keeps them when it is first due in the month it '
        'started (#132)', () {
      final p = InstallmentPlan(
        id: 'p',
        name: 'Laptop',
        principal: egp(3600000),
        rateBp: 1800,
        method: FinancingMethod.flat,
        months: 12,
        firstDue: d(2026, 10, 31),
        accountId: 'visa',
        policy: SchedulePolicy(
          kind: SchedulePolicyKind.simple,
          requestDate: d(2026, 10, 1),
        ),
      );
      expect(planTrueCost(p, cardDueDay: null).nominalPercent, 31.7);
    });
  });

  group('a simple plan keeps the firstDue schedule', () {
    test('each Installment is posted and due on its own due date', () {
      final obligations = planObligations(
        plan: plan(
          principal: egp(3600000),
          rateBp: 0,
          months: 12,
          firstDue: d(2026, 10, 25),
          policy: SchedulePolicy.simple,
        ),
        cardDueDay: null,
      );
      expect(obligations, hasLength(12));
      expect(obligations.first.postingDate, d(2026, 10, 25));
      expect(obligations.first.policyDueDate, d(2026, 10, 25));
      expect(obligations.last.policyDueDate, d(2027, 9, 25));
      expect(obligations.first.amount, egp(300000));
    });
  });

  group('grace shifts the due date', () {
    test('the effective due date is the policy due date plus the grace days',
        () {
      expect(obligation(grace: 5).effectiveDueDate, d(2026, 4, 30));
      expect(obligation(grace: 0).effectiveDueDate, d(2026, 4, 25));
    });

    test('inside the grace the status is due, not overdue', () {
      final o = obligation(due: d(2026, 4, 25), grace: 5);
      expect(paymentStatus(o, d(2026, 4, 25)), PaymentStatus.due);
      expect(paymentStatus(o, d(2026, 4, 28)), PaymentStatus.due);
      expect(paymentStatus(o, d(2026, 4, 30)), PaymentStatus.due);
      // The day after the adjusted date it is overdue.
      expect(paymentStatus(o, d(2026, 5, 1)), PaymentStatus.overdue);
    });
  });

  group('the status is derived from the dates and the payments', () {
    test('scheduled before it posts, posted until it is due, then due', () {
      final o = obligation(posting: d(2026, 3, 1), due: d(2026, 4, 25));
      expect(paymentStatus(o, d(2026, 2, 28)), PaymentStatus.scheduled);
      expect(paymentStatus(o, d(2026, 3, 1)), PaymentStatus.posted);
      expect(paymentStatus(o, d(2026, 4, 24)), PaymentStatus.posted);
      expect(paymentStatus(o, d(2026, 4, 25)), PaymentStatus.due);
      expect(paymentStatus(o, d(2026, 4, 26)), PaymentStatus.overdue);
    });

    test('paid once the payments cover it, whatever the date', () {
      final o = obligation(paid: 10000);
      expect(paymentStatus(o, d(2026, 1, 1)), PaymentStatus.paid);
      expect(paymentStatus(o, d(2026, 12, 1)), PaymentStatus.paid);
    });

    test('a partial payment leaves it not yet paid', () {
      final o = obligation(paid: 4000);
      expect(o.remaining, egp(6000));
      expect(paymentStatus(o, d(2026, 3, 10)), PaymentStatus.posted);
      expect(paymentStatus(o, d(2026, 5, 1)), PaymentStatus.overdue);
    });

    test('cancelled wins over every other state', () {
      expect(
        paymentStatus(obligation(cancelled: true), d(2026, 5, 1)),
        PaymentStatus.cancelled,
      );
    });

    test('an overdue one that is then paid reads paid', () {
      final o = obligation(due: d(2026, 4, 25), paid: 10000);
      expect(paymentStatus(o, d(2026, 6, 1)), PaymentStatus.paid);
    });
  });

  group('the financial events of an obligation', () {
    test('a created, posted, due and paid event, each dated', () {
      final events = financialEvents(
        obligation(paid: 10000, paidDate: d(2026, 4, 20)),
      );
      expect(events.map((e) => e.kind), [
        FinancialEventKind.created,
        FinancialEventKind.posted,
        FinancialEventKind.due,
        FinancialEventKind.paid,
      ]);
      expect(
        events.firstWhere((e) => e.kind == FinancialEventKind.posted).date,
        d(2026, 3, 1),
      );
      expect(
        events.firstWhere((e) => e.kind == FinancialEventKind.due).date,
        d(2026, 4, 25),
      );
      // The paid event carries the real payment date, not the due date.
      expect(
        events.firstWhere((e) => e.kind == FinancialEventKind.paid).date,
        d(2026, 4, 20),
      );
    });

    test('an unpaid obligation has no paid event; a cancelled one says so', () {
      expect(
        financialEvents(obligation()).any(
          (e) => e.kind == FinancialEventKind.paid,
        ),
        isFalse,
      );
      expect(
        financialEvents(obligation(cancelled: true)).last.kind,
        FinancialEventKind.cancelled,
      );
    });
  });

  group('what a plan owes', () {
    test('sums the principal lines and the fee obligations, each once', () {
      // An upfront-commission plan: the schedule's total already includes the
      // commission, so Still owed must not add it twice.
      final p = plan(policy: SchedulePolicy.nbe(requestDate: d(2026, 2, 5)));
      final lines = installmentLines(p, const []);
      final obligations = planObligations(plan: p, cardDueDay: 25);
      final owed = planOwed(
        plan: p,
        lines: lines,
        feeObligations: obligations
            .where((o) => o.kind == ObligationKind.commission)
            .toList(),
      );
      // Principal 895.00 + commission 75.63 = 970.63, counted exactly once.
      expect(owed, egp(97063));
      expect(p.schedule.total, egp(97063));
    });

    test('a partial payment lowers what is owed', () {
      final p = plan(rateBp: 0, months: 6, policy: SchedulePolicy.simple);
      final lines = installmentLines(p, const []);
      final first = lines.first;
      final paid = installmentLines(p, [
        InstallmentPayment(
          id: 'x',
          planId: p.id,
          installmentIndex: 0,
          amount: egp(1000),
          paidDate: d(2026, 3, 1),
        ),
      ]);
      final owed = planOwed(plan: p, lines: paid, feeObligations: const []);
      expect(owed.minorUnits, p.schedule.total.minorUnits - 1000);
      expect(first.remaining, egp(14917));
    });
  });

  group('what a card owes', () {    test('confirmed owed plus the outstanding obligations, each once', () {
      final debt = cardDebt(egp(-320000), [
        obligation(amount: 10000, paid: 4000), // 6,000 outstanding
        obligation(amount: 20000), // 20,000 outstanding
      ]);
      expect(debt.confirmedOwed, egp(320000));
      expect(debt.outstanding, egp(26000));
      expect(debt.total, egp(346000));
    });

    test('a positive card balance owes nothing on its own', () {
      final debt = cardDebt(egp(5000), [obligation(amount: 10000)]);
      expect(debt.confirmedOwed, egp(0));
      expect(debt.total, egp(10000));
    });

    test('a paid or cancelled obligation adds nothing', () {
      final debt = cardDebt(egp(-100000), [
        obligation(amount: 10000, paid: 10000),
        obligation(amount: 10000, cancelled: true),
      ]);
      expect(debt.outstanding, egp(0));
      expect(debt.total, egp(100000));
    });
  });
}
