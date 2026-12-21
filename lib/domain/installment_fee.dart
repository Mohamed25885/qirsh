import 'calendar_day.dart';
import 'installment.dart';
import 'installment_plan.dart';
import 'money.dart';
import 'obligation.dart';
import 'recurrence.dart';

/// What a fee charged beside a plan's Installments is for (ADR 0041). A
/// commission is its own kind; the rest are fees.
enum FeeKind { commission, processing, admin, insurance, other }

/// A fee a plan charges beside its principal Installments (ADR 0041): a kind,
/// an amount, a [PaymentTiming] and — for a recurring fee — the existing
/// [Recurrence]. Each occurrence generates its own obligation.
final class InstallmentFee {
  const InstallmentFee({
    required this.id,
    required this.planId,
    required this.kind,
    required this.label,
    required this.amount,
    required this.timing,
    this.recurrence,
  });

  final String id;
  final String planId;
  final FeeKind kind;

  /// The name shown in the Entry Title (`"<plan> · <label>"`).
  final String label;
  final Money amount;
  final PaymentTiming timing;

  /// How a [PaymentTiming.recurring] fee repeats; null otherwise.
  final Recurrence? recurrence;

  /// A commission is a commission obligation; every other kind is a fee.
  ObligationKind get obligationKind =>
      kind == FeeKind.commission ? ObligationKind.commission : ObligationKind.fee;
}

/// One payment toward a fee occurrence (ADR 0041), or toward the plan's own
/// commission ([feeId] null). A payment from an Account also has a linked
/// Confirmed `expense` Entry in the Fees Category ([entryId]); a payment from
/// External has none.
final class FeePayment {
  const FeePayment({
    required this.id,
    required this.planId,
    required this.occurrenceIndex,
    required this.amount,
    required this.paidDate,
    this.feeId,
    this.accountId,
    this.entryId,
  });

  final String id;
  final String planId;

  /// The fee this pays; null for the plan's own commission.
  final String? feeId;
  final int occurrenceIndex;
  final Money amount;

  /// The Account the money came from; null for External.
  final String? accountId;
  final CalendarDay paidDate;

  /// The Confirmed expense Entry that moved the money, if it came from an
  /// Account.
  final String? entryId;
}

/// Every obligation a plan's [fees] make (ADR 0041), dated by the plan's
/// policy like its principal Installments. [cardDueDay] is the charged card's
/// due day, or null. A recurring fee makes one obligation per occurrence
/// across the plan's months.
List<PaymentObligation> feeObligations({
  required InstallmentPlan plan,
  required List<InstallmentFee> fees,
  required int? cardDueDay,
  List<FeePayment> payments = const [],
}) {
  final policy = plan.policy;
  final obligations = <PaymentObligation>[];
  for (final fee in fees) {
    final graceDays = fee.obligationKind == ObligationKind.commission
        ? policy.graceDaysCommission
        : policy.graceDaysPrincipal;
    final postings = _feePostings(plan, fee);
    for (var i = 0; i < postings.length; i++) {
      final posting = postings[i];
      var paid = 0;
      CalendarDay? paidDate;
      for (final p in payments) {
        if (p.feeId != fee.id || p.occurrenceIndex != i) continue;
        paid += p.amount.minorUnits;
        paidDate = p.paidDate;
      }
      obligations.add(
        PaymentObligation(
          kind: fee.obligationKind,
          index: i,
          amount: fee.amount,
          postingDate: posting,
          policyDueDate: cardDueDay == null
              ? posting
              : posting.firstOfNextMonth.nextDayOfMonth(cardDueDay),
          graceDays: graceDays,
          paidMinorUnits: paid,
          paidDate: paidDate,
          cancelled: false,
          label: fee.label,
          feeId: fee.id,
        ),
      );
    }
  }
  return obligations;
}

/// Everything [plan] charges beside its principal Installments: its own
/// commission, then every occurrence of its [fees], each with what [payments]
/// have paid toward it (ADR 0040, 0041).
List<PaymentObligation> planCharges({
  required InstallmentPlan plan,
  required List<InstallmentFee> fees,
  required int? cardDueDay,
  Iterable<FeePayment> payments = const [],
}) {
  final own = [
    for (final p in payments)
      if (p.planId == plan.id) p,
  ];
  var paid = 0;
  CalendarDay? paidDate;
  for (final p in own) {
    if (p.feeId != null) continue;
    paid += p.amount.minorUnits;
    if (paidDate == null || p.paidDate > paidDate) paidDate = p.paidDate;
  }
  return [
    ...planObligations(
      plan: plan,
      cardDueDay: cardDueDay,
      commissionPaidMinorUnits: paid,
      commissionPaidDate: paidDate,
    ).where((o) => o.kind == ObligationKind.commission),
    ...feeObligations(
      plan: plan,
      fees: [
        for (final f in fees)
          if (f.planId == plan.id) f,
      ],
      cardDueDay: cardDueDay,
      payments: own,
    ),
  ];
}

/// The posting date of each occurrence of [fee] (ADR 0041): once for an
/// upfront / first-payment / final-payment fee, or one per [Recurrence] step
/// across the plan's months for a recurring one.
List<CalendarDay> _feePostings(InstallmentPlan plan, InstallmentFee fee) {
  final first = plan.firstDue;
  final last = installmentDueDate(first, plan.months - 1);
  switch (fee.timing) {
    case PaymentTiming.upfront:
      final request = plan.policy.requestDate;
      return [request ?? first];
    case PaymentTiming.firstPayment:
      return [first];
    case PaymentTiming.finalPayment:
      return [last];
    case PaymentTiming.recurring:
      // One obligation per occurrence of the fee's own Recurrence across the
      // plan's months. Dates come from the existing rule, not a second one.
      final recurrence =
          fee.recurrence ?? const Recurrence(RecurrenceUnit.months);
      return recurrence.between(first, first, last);
  }
}
