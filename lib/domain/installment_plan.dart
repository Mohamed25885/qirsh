import 'calendar_day.dart';
import 'exchange_rate_snapshot.dart';
import 'installment.dart';
import 'installment_fee.dart';
import 'money.dart';
import 'obligation.dart';

/// An Installment Plan as the screens need it (ADR 0038): its terms and the
/// schedule worked out from them.
final class InstallmentPlan {
  const InstallmentPlan({
    required this.id,
    required this.name,
    required this.principal,
    required this.rateBp,
    required this.method,
    required this.months,
    required this.firstDue,
    required this.accountId,
    this.rateBasis = RateBasis.annual,
    this.purchase,
    this.purchaseDate,
    this.exchangeRate,
    this.policy = SchedulePolicy.simple,
  });

  final String id;
  final String name;

  /// The repayment principal, in [currency] (the charged Account's currency).
  final Money principal;

  /// The quoted rate in basis points (18% is 1800).
  final int rateBp;
  final FinancingMethod method;

  /// What the quoted rate is quoted against; annual for a plan saved before
  /// rate bases existed (ADR 0038).
  final RateBasis rateBasis;
  final int months;
  final CalendarDay firstDue;

  /// The Account the plan is charged to; its currency is the plan's.
  final String accountId;

  /// The original purchase, in the purchase currency, when it differs from
  /// the repayment currency (ADR 0039). Null for a same-currency plan.
  final Money? purchase;

  /// The day the purchase was made. Null for a same-currency plan.
  final CalendarDay? purchaseDate;

  /// The rate the purchase was converted at, kept as a snapshot and never
  /// re-derived (ADR 0039). Null for a same-currency plan.
  final ExchangeRateSnapshot? exchangeRate;

  /// How the plan posts its charges and when they fall due (ADR 0040);
  /// [SchedulePolicy.simple] for a plan saved before policies existed.
  final SchedulePolicy policy;

  /// The day the plan started (ADR 0050); null for one saved without it.
  CalendarDay? get start => policy.requestDate ?? purchaseDate;

  String get currency => principal.currency;

  /// Whether the purchase was made in another currency than the plan is
  /// repaid in.
  bool get isCrossCurrency => purchase != null;

  /// The currency the purchase was made in; the repayment currency when the
  /// plan is same-currency.
  String get purchaseCurrency => purchase?.currency ?? currency;

  /// The schedule: each Installment's amount, the total and the True Cost.
  InstallmentSchedule get schedule => installmentScheduleFor(
    InstallmentTerms(
      principal: principal,
      method: method,
      rateBp: rateBp,
      rateBasis: rateBasis,
      months: months,
    ),
  );

  /// The due date of Installment [index] (0 is [firstDue]).
  CalendarDay dueDate(int index) => installmentDueDate(firstDue, index);
}

/// One payment toward an Installment (ADR 0038). A payment from an Account
/// moved money out of it (its [entryId] is the Confirmed Entry); a payment
/// from External has neither.
final class InstallmentPayment {
  const InstallmentPayment({
    required this.id,
    required this.planId,
    required this.installmentIndex,
    required this.amount,
    required this.paidDate,
    this.accountId,
    this.entryId,
  });

  final String id;
  final String planId;
  final int installmentIndex;
  final Money amount;

  /// The Account the money came from; null for External.
  final String? accountId;
  final CalendarDay paidDate;

  /// The Entry that moved the money, if it came from an Account.
  final String? entryId;
}

/// How one Installment stands, given the payments made toward it.
enum InstallmentState { paid, partial, scheduled }

/// One Installment of a plan as the detail screen lists it.
final class InstallmentLine {
  const InstallmentLine({
    required this.index,
    required this.dueDate,
    required this.amount,
    required this.paid,
    required this.state,
  });

  /// 0-based.
  final int index;
  final CalendarDay dueDate;

  /// What the schedule says this Installment is.
  final Money amount;

  /// What has been paid toward it.
  final Money paid;
  final InstallmentState state;

  /// What is still owed on it, never below zero.
  Money get remaining => Money(
    amount.minorUnits - paid.minorUnits < 0
        ? 0
        : amount.minorUnits - paid.minorUnits,
    amount.currency,
  );
}

/// Every Installment of [plan], with what has been paid toward each, in
/// order (ADR 0038).
List<InstallmentLine> installmentLines(
  InstallmentPlan plan,
  Iterable<InstallmentPayment> payments,
) {
  final schedule = plan.schedule;
  final paid = <int, int>{};
  for (final p in payments) {
    if (p.planId != plan.id) continue;
    if (p.installmentIndex < 0 || p.installmentIndex >= plan.months) continue;
    paid[p.installmentIndex] =
        (paid[p.installmentIndex] ?? 0) + p.amount.minorUnits;
  }
  return [
    for (var i = 0; i < plan.months; i++)
      () {
        final amount = schedule.amounts[i];
        final p = paid[i] ?? 0;
        final state = p <= 0
            ? InstallmentState.scheduled
            : p >= amount.minorUnits
            ? InstallmentState.paid
            : InstallmentState.partial;
        return InstallmentLine(
          index: i,
          dueDate: plan.dueDate(i),
          amount: amount,
          paid: Money(p, amount.currency),
          state: state,
        );
      }(),
  ];
}

/// What a plan still owes (ADR 0038, 0041): what is left on each Installment,
/// plus what is left of its commission and [fees].
Money installmentPlanOwed(
  InstallmentPlan plan,
  Iterable<InstallmentPayment> payments, {
  List<InstallmentFee> fees = const [],
  Iterable<FeePayment> feePayments = const [],
}) => planOwed(
  plan: plan,
  lines: installmentLines(plan, payments),
  // What is owed doesn't depend on when it is due.
  feeObligations: planCharges(
    plan: plan,
    fees: fees,
    cardDueDay: null,
    payments: feePayments,
  ),
);

/// How many Installments are not paid in full yet.
int installmentsLeft(
  InstallmentPlan plan,
  Iterable<InstallmentPayment> payments,
) => installmentLines(
  plan,
  payments,
).where((l) => l.state != InstallmentState.paid).length;
