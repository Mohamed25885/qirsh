import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/installment.dart';
import 'package:qirsh/domain/installment_fee.dart';
import 'package:qirsh/domain/installment_plan.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/obligation.dart';
import 'package:qirsh/domain/recurrence.dart';

Money egp(int minor) => Money(minor, 'EGP');
CalendarDay d(int y, int m, int day) => CalendarDay(y, m, day);

InstallmentPlan plan({SchedulePolicy? policy}) => InstallmentPlan(
  id: 'p',
  name: 'Laptop',
  principal: egp(89500),
  rateBp: 845,
  method: FinancingMethod.upfrontCommission,
  months: 6,
  firstDue: d(2026, 3, 1),
  accountId: 'visa',
  policy: policy ?? SchedulePolicy.nbe(requestDate: d(2026, 2, 5)),
);

InstallmentFee fee({
  String id = 'f1',
  FeeKind kind = FeeKind.processing,
  String label = 'processing',
  int amount = 5000,
  PaymentTiming timing = PaymentTiming.upfront,
  Recurrence? recurrence,
}) => InstallmentFee(
  id: id,
  planId: 'p',
  kind: kind,
  label: label,
  amount: egp(amount),
  timing: timing,
  recurrence: recurrence,
);

void main() {
  group('a fee kind', () {
    test('a commission fee is a commission obligation; the rest are fees', () {
      expect(
        fee(kind: FeeKind.commission).obligationKind,
        ObligationKind.commission,
      );
      for (final kind in [
        FeeKind.processing,
        FeeKind.admin,
        FeeKind.insurance,
        FeeKind.other,
      ]) {
        expect(fee(kind: kind).obligationKind, ObligationKind.fee);
      }
    });
  });

  group('fee obligations come from the plan policy', () {
    test('an upfront fee is posted at the request date and due the card\'s '
        'due day the following month', () {
      final obligations = feeObligations(
        plan: plan(),
        fees: [fee(timing: PaymentTiming.upfront)],
        cardDueDay: 25,
      );
      expect(obligations, hasLength(1));
      final o = obligations.single;
      expect(o.kind, ObligationKind.fee);
      expect(o.label, 'processing');
      expect(o.amount, egp(5000));
      expect(o.postingDate, d(2026, 2, 5));
      expect(o.policyDueDate, d(2026, 3, 25));
    });

    test('a fee due with the first payment is posted with the first principal '
        'Installment', () {
      final obligations = feeObligations(
        plan: plan(),
        fees: [fee(timing: PaymentTiming.firstPayment)],
        cardDueDay: 25,
      );
      final o = obligations.single;
      // The first principal is posted 1 March (NBE), so is the fee.
      expect(o.postingDate, d(2026, 3, 1));
      expect(o.policyDueDate, d(2026, 4, 25));
    });

    test('a fee due with the last payment is posted with the last principal '
        'Installment', () {
      final obligations = feeObligations(
        plan: plan(),
        fees: [fee(timing: PaymentTiming.finalPayment)],
        cardDueDay: 25,
      );
      final o = obligations.single;
      // The 6th principal is posted 1 August (1 Mar + 5 months).
      expect(o.postingDate, d(2026, 8, 1));
      expect(o.policyDueDate, d(2026, 9, 25));
    });

    test('a recurring fee makes one obligation per occurrence', () {
      final obligations = feeObligations(
        plan: plan(),
        fees: [
          fee(
            timing: PaymentTiming.recurring,
            recurrence: const Recurrence(RecurrenceUnit.months),
          ),
        ],
        cardDueDay: 25,
      );
      // One a month for the plan's six months.
      expect(obligations, hasLength(6));
      expect(obligations.first.postingDate, d(2026, 3, 1));
      expect(obligations[1].postingDate, d(2026, 4, 1));
      expect(obligations.last.postingDate, d(2026, 8, 1));
      // Each occurrence is its own obligation with its own index.
      expect(obligations.map((o) => o.index).toSet(), {0, 1, 2, 3, 4, 5});
    });

    test('several fees each make their own obligations', () {
      final obligations = feeObligations(
        plan: plan(),
        fees: [
          fee(id: 'a', label: 'processing', amount: 5000),
          fee(id: 'b', kind: FeeKind.insurance, label: 'insurance', amount: 3000),
        ],
        cardDueDay: 25,
      );
      expect(obligations, hasLength(2));
      expect(obligations.map((o) => o.label).toSet(), {
        'processing',
        'insurance',
      });
    });

    test('a fee carries the commission grace for a commission, the principal '
        'grace for the rest', () {
      final obligations = feeObligations(
        plan: plan(
          policy: SchedulePolicy.nbe(
            requestDate: d(2026, 2, 5),
            graceDaysPrincipal: 3,
            graceDaysCommission: 5,
          ),
        ),
        fees: [
          fee(id: 'a', kind: FeeKind.commission, label: 'commission'),
          fee(id: 'b', label: 'processing'),
        ],
        cardDueDay: 25,
      );
      expect(
        obligations.firstWhere((o) => o.label == 'commission').graceDays,
        5,
      );
      expect(obligations.firstWhere((o) => o.label == 'processing').graceDays, 3);
    });
  });

  group('the fee Entry Title', () {
    test('a fee Entry is titled "<plan> · <fee label>"', () {
      expect(feeEntryTitle('Laptop', fee(label: 'processing')), 'Laptop · processing');
      expect(
        feeEntryTitle('Laptop', fee(kind: FeeKind.commission, label: 'commission')),
        'Laptop · commission',
      );
    });
  });
}
