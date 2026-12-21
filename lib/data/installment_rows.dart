import '../domain/calendar_day.dart';
import '../domain/exchange_rate_snapshot.dart';
import '../domain/installment_fee.dart';
import '../domain/installment_plan.dart';
import '../domain/money.dart';
import '../domain/obligation.dart';
import '../domain/rate.dart';
import '../domain/recurrence.dart';
import 'database.dart';

/// Stored Installment rows as the domain reads them (ADR 0038, 0041).

InstallmentPlan planOfRow(InstallmentPlanRow r) => InstallmentPlan(
  id: r.id,
  name: r.name,
  principal: Money(r.principal, r.currency),
  rateBp: r.rateBp,
  method: r.rateType,
  rateBasis: r.rateBasis,
  months: r.months,
  firstDue: CalendarDay.parse(r.firstDue),
  accountId: r.accountId,
  purchase: r.purchaseAmount == null || r.purchaseCurrency == null
      ? null
      : Money(r.purchaseAmount!, r.purchaseCurrency!),
  purchaseDate: r.purchaseDate == null
      ? null
      : CalendarDay.parse(r.purchaseDate!),
  exchangeRate: r.exchangeRate == null
      ? null
      : ExchangeRateSnapshot(
          rate: Rate.tryParse(r.exchangeRate!)!,
          kind: r.exchangeRateKind!,
          effectiveDate: CalendarDay.parse(r.exchangeRateEffectiveDate!),
          recordedDate: CalendarDay.parse(r.exchangeRateRecordedDate!),
        ),
  policy: SchedulePolicy(
    kind: r.policyKind,
    requestDate: r.requestDate == null
        ? null
        : CalendarDay.parse(r.requestDate!),
    graceDaysPrincipal: r.graceDaysPrincipal,
    graceDaysCommission: r.graceDaysCommission,
  ),
);

InstallmentFee feeOfRow(InstallmentFeeRow r) => InstallmentFee(
  id: r.id,
  planId: r.planId,
  kind: r.kind,
  label: r.label,
  amount: Money(r.amount, r.currency),
  timing: r.timing,
  recurrence: r.unit == null ? null : Recurrence(r.unit!, r.every ?? 1),
);

FeePayment feePaymentOfRow(InstallmentFeePaymentRow r) => FeePayment(
  id: r.id,
  planId: r.planId,
  feeId: r.feeId,
  occurrenceIndex: r.occurrenceIndex,
  amount: Money(r.amount, r.currency),
  accountId: r.accountId,
  paidDate: CalendarDay.parse(r.paidDate),
  entryId: r.entryId,
);
