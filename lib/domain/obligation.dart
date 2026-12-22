import 'calendar_day.dart';
import 'installment.dart';
import 'installment_plan.dart';
import 'money.dart';

/// What a Payment Obligation is for (ADR 0040): one of a plan's principal
/// Installments, its commission, or a fee charged beside them (the fee kinds
/// arrive with ticket #103).
enum ObligationKind { principal, commission, fee }

/// When a charge falls relative to the plan (ADR 0040), stored as data.
enum PaymentTiming {
  /// Charged once, at the start.
  upfront,

  /// Charged with the first Installment.
  firstPayment,

  /// Charged every period, per its Recurrence.
  recurring,

  /// Charged with the last Installment.
  finalPayment,
}

/// How a Payment Obligation stands, **derived** from its dates, its payment
/// records and an injected current date — never stored (ADR 0040).
enum PaymentStatus {
  /// Before its posting date.
  scheduled,

  /// Posted, but not due yet.
  posted,

  /// Due today, inside its grace.
  due,

  /// Past its adjusted due date and not paid.
  overdue,

  /// Fully paid.
  paid,

  /// Cancelled; it never counts again.
  cancelled,
}

/// A dated step in an obligation's life (ADR 0040): when it was created,
/// posted, fell due, was paid or was cancelled.
enum FinancialEventKind { created, posted, due, paid, cancelled }

/// One dated event of an obligation (ADR 0040).
final class FinancialEvent {
  const FinancialEvent(this.kind, this.date);

  final FinancialEventKind kind;
  final CalendarDay date;
}

/// A charge a plan puts on its charged Account, with its own posting date and
/// payment due date (ADR 0040). A charge being calculated, posted, payable and
/// paid are four different things; an obligation carries its own dates and
/// derives its status rather than storing one.
final class PaymentObligation {
  const PaymentObligation({
    required this.kind,
    required this.index,
    required this.amount,
    required this.postingDate,
    required this.policyDueDate,
    required this.graceDays,
    required this.paidMinorUnits,
    required this.cancelled,
    this.paidDate,
    this.label,
    this.feeId,
  });

  /// What it is for.
  final ObligationKind kind;

  /// Which principal Installment, 0-based; 0 for a commission or fee.
  final int index;

  /// What the plan charges.
  final Money amount;

  /// The day it is charged to the Account.
  final CalendarDay postingDate;

  /// The due date the policy gives it, before grace.
  final CalendarDay policyDueDate;

  /// The grace days for this obligation, independent of the principal's
  /// (ADR 0040).
  final int graceDays;

  /// How much has actually been paid toward it.
  final int paidMinorUnits;

  /// The day the last payment toward it was made, when one has been; null
  /// until it is paid. The `paid` FinancialEvent is dated with it.
  final CalendarDay? paidDate;

  /// Whether the user cancelled it; a cancelled obligation never counts.
  final bool cancelled;

  /// A commission's or fee's name, for the `expense` Title; null for a
  /// principal Installment.
  final String? label;

  /// The fee this obligation belongs to, when it is a fee; null otherwise.
  final String? feeId;

  /// The day it is really due: the policy due date plus the grace days. Grace
  /// **shifts** the due date; it is not a tolerance window (ADR 0040).
  CalendarDay get effectiveDueDate => policyDueDate.plusDays(graceDays);

  /// What is still owed on it, never below zero.
  Money get remaining {
    final left = amount.minorUnits - paidMinorUnits;
    return Money(left < 0 ? 0 : left, amount.currency);
  }

  bool get isPaid => remaining.minorUnits == 0;

  String get currency => amount.currency;
}

/// A plan's schedule policy (ADR 0040): how it posts and when it is due,
/// stored as data. The NBE shape is one preset of this, never an engine
/// branch.
final class SchedulePolicy {
  const SchedulePolicy({
    required this.kind,
    this.requestDate,
    this.graceDaysPrincipal = 0,
    this.graceDaysCommission = 0,
  });

  /// The simplest policy: every Installment is posted and due on its own due
  /// date, and nothing else is charged.
  static const simple = SchedulePolicy(kind: SchedulePolicyKind.simple);

  /// The NBE-style preset, built from the request date (ADR 0040): an 8.45%
  /// commission posted in the request month and due the charged card's due
  /// day the following month; the first principal Installment posted on the
  /// **1st of the month following** the request month, each due the card's
  /// due day the month after its posting.
  static SchedulePolicy nbe({
    required CalendarDay requestDate,
    int graceDaysPrincipal = 0,
    int graceDaysCommission = 0,
  }) => SchedulePolicy(
    kind: SchedulePolicyKind.nbe,
    requestDate: requestDate,
    graceDaysPrincipal: graceDaysPrincipal,
    graceDaysCommission: graceDaysCommission,
  );

  final SchedulePolicyKind kind;

  /// The installment request date (ADR 0039/0040); drives the NBE posting.
  final CalendarDay? requestDate;

  /// Extra days before a principal Installment is overdue.
  final int graceDaysPrincipal;

  /// Extra days before a commission is overdue.
  final int graceDaysCommission;
}

/// Which posting/due rule a plan uses (ADR 0040).
enum SchedulePolicyKind { simple, nbe }

/// What a set of payments adds up to, and the day of the latest one.
({int minorUnits, CalendarDay? lastDate}) paidToward(
  Iterable<(Money, CalendarDay)> payments,
) {
  var paid = 0;
  CalendarDay? last;
  for (final (amount, date) in payments) {
    paid += amount.minorUnits;
    if (last == null || date > last) last = date;
  }
  return (minorUnits: paid, lastDate: last);
}

/// Every obligation a plan creates (ADR 0040): its own commission, when the
/// method charges one separately, then one per principal Installment with what
/// [payments] have paid toward it. [cardDueDay] is the charged Credit Card's
/// due day; null (not a card, or a card with none) makes each charge due the
/// day it is posted.
List<PaymentObligation> planObligations({
  required InstallmentPlan plan,
  required int? cardDueDay,
  Iterable<InstallmentPayment> payments = const [],
  int commissionPaidMinorUnits = 0,
  CalendarDay? commissionPaidDate,
}) {
  final schedule = plan.schedule;
  final policy = plan.policy;
  final nbe = policy.kind == SchedulePolicyKind.nbe;
  CalendarDay dueAfter(CalendarDay posting) => !nbe || cardDueDay == null
      ? posting
      : posting.firstOfNextMonth.nextDayOfMonth(cardDueDay);
  final obligations = <PaymentObligation>[];
  // A financed commission is already inside the Installments, and a
  // flat/reducing rate is interest, so neither adds one (ADR 0038, 0040).
  if (plan.method == FinancingMethod.upfrontCommission &&
      schedule.commission.minorUnits > 0) {
    final posting = policy.requestDate ?? plan.firstDue;
    obligations.add(
      PaymentObligation(
        kind: ObligationKind.commission,
        index: 0,
        amount: schedule.commission,
        postingDate: posting,
        policyDueDate: dueAfter(posting),
        graceDays: policy.graceDaysCommission,
        paidMinorUnits: commissionPaidMinorUnits,
        paidDate: commissionPaidDate,
        cancelled: false,
        label: 'commission',
      ),
    );
  }
  // Under the NBE preset the first Installment is posted on the 1st of the
  // month after the request, and later ones on the 1st of each month after.
  var nbePosting = nbe ? policy.requestDate!.firstOfNextMonth : null;
  for (var i = 0; i < plan.months; i++) {
    final posting = nbePosting ?? plan.dueDate(i);
    final paid = paidToward([
      for (final p in payments)
        if (p.planId == plan.id && p.installmentIndex == i)
          (p.amount, p.paidDate),
    ]);
    obligations.add(
      PaymentObligation(
        kind: ObligationKind.principal,
        index: i,
        amount: schedule.amounts[i],
        postingDate: posting,
        policyDueDate: dueAfter(posting),
        graceDays: policy.graceDaysPrincipal,
        paidMinorUnits: paid.minorUnits,
        paidDate: paid.lastDate,
        cancelled: false,
      ),
    );
    nbePosting = nbePosting?.firstOfNextMonth;
  }
  return obligations;
}

/// The True Cost of [plan] over the months its charges are really due
/// (ADR 0038): counted from the request month under the NBE preset, else one
/// month apart from the purchase, as the schedule alone gives it. A simple
/// plan's first due date is the user's to pick, and a day in the start's own
/// month would count as no month at all.
TrueCost planTrueCost(InstallmentPlan plan, {required int? cardDueDay}) {
  final request = plan.policy.requestDate;
  if (request == null || plan.policy.kind == SchedulePolicyKind.simple) {
    final schedule = plan.schedule;
    return TrueCost(
      nominalPercent: schedule.trueCostPercent,
      effectivePercent: schedule.trueCostEffectivePercent,
    );
  }
  int month(CalendarDay day) => day.year * 12 + day.month;
  return solveTrueCost([
        TrueCostFlow(0, -plan.principal.minorUnits),
        for (final o in planObligations(plan: plan, cardDueDay: cardDueDay))
          TrueCostFlow(
            month(o.effectiveDueDate) - month(request),
            o.amount.minorUnits,
          ),
      ]) ??
      const TrueCost(nominalPercent: 0, effectivePercent: 0);
}

/// How [o] stands on [today], derived (ADR 0040). Never stored.
PaymentStatus paymentStatus(PaymentObligation o, CalendarDay today) {
  if (o.cancelled) return PaymentStatus.cancelled;
  if (o.isPaid) return PaymentStatus.paid;
  if (today < o.postingDate) return PaymentStatus.scheduled;
  // It is payable from its policy due date, and stays Due through the grace;
  // only past the adjusted date does it become Overdue (ADR 0040).
  if (today < o.policyDueDate) return PaymentStatus.posted;
  if (today <= o.effectiveDueDate) return PaymentStatus.due;
  return PaymentStatus.overdue;
}

/// The dated events of [o] (ADR 0040): created and posted always, due always,
/// paid when it is paid, cancelled when it is cancelled. The paid event is
/// dated at the actual payment date, falling back to the due date only when
/// the caller gave none.
List<FinancialEvent> financialEvents(PaymentObligation o) => [
  FinancialEvent(FinancialEventKind.created, o.postingDate),
  FinancialEvent(FinancialEventKind.posted, o.postingDate),
  FinancialEvent(FinancialEventKind.due, o.effectiveDueDate),
  if (o.isPaid)
    FinancialEvent(
      FinancialEventKind.paid,
      o.paidDate ?? o.effectiveDueDate,
    ),
  if (o.cancelled)
    FinancialEvent(FinancialEventKind.cancelled, o.effectiveDueDate),
];

/// What a Credit Card owes: the confirmed ledger balance (the negative
/// balance, as a positive amount) plus the plan obligations still outstanding
/// (ADR 0040). A Pending projection counts toward nothing, so an obligation is
/// added exactly once and is never double-counted.
final class CardDebt {
  const CardDebt({
    required this.confirmedOwed,
    required this.outstanding,
  });

  /// What the confirmed ledger says the card owes (zero when it is in credit).
  final Money confirmedOwed;

  /// The plan obligations not yet paid or cancelled.
  final Money outstanding;

  /// What the card really owes, and what the bank will ask for.
  Money get total => Money(
    confirmedOwed.minorUnits + outstanding.minorUnits,
    confirmedOwed.currency,
  );
}

/// The debt of a card whose confirmed [balance] is what its Legs sum to,
/// across its outstanding [obligations] (ADR 0040).
CardDebt cardDebt(Money balance, Iterable<PaymentObligation> obligations) {
  final owed = balance.minorUnits < 0 ? -balance.minorUnits : 0;
  var outstanding = 0;
  for (final o in obligations) {
    if (o.cancelled) continue;
    outstanding += o.remaining.minorUnits;
  }
  return CardDebt(
    confirmedOwed: Money(owed, balance.currency),
    outstanding: Money(outstanding, balance.currency),
  );
}

/// What a plan still owes across every outstanding obligation (ADR 0040): its
/// principal Installments (each line's remaining) plus its fees and commission.
/// A charge is counted **exactly once** — the schedule's total already includes
/// an upfront commission, so the principal lines are summed, never the
/// schedule total, and the commission is not added twice.
Money planOwed({
  required InstallmentPlan plan,
  required Iterable<InstallmentLine> lines,
  required Iterable<PaymentObligation> feeObligations,
}) {
  var owed = 0;
  for (final l in lines) {
    owed += l.remaining.minorUnits;
  }
  for (final o in feeObligations) {
    if (o.cancelled) continue;
    owed += o.remaining.minorUnits;
  }
  return Money(owed, plan.currency);
}
