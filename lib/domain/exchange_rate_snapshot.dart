import 'calendar_day.dart';
import 'money.dart';
import 'rate.dart';

/// The exchange rate a cross-currency Installment Plan was made at, kept
/// exactly and never re-derived (ADR 0039). The [rate] converts the purchase
/// currency into the repayment currency.
///
/// It is immutable: a plan read back after the market moves keeps this
/// snapshot, so a historical plan never changes because the market did.
final class ExchangeRateSnapshot {
  const ExchangeRateSnapshot({
    required this.rate,
    required this.kind,
    required this.effectiveDate,
    required this.recordedDate,
  });

  /// How many units of the repayment currency one unit of the purchase
  /// currency buys, kept as an exact decimal (ADR 0017).
  final Rate rate;

  /// How the rate came to be; a typed rate is [RateKind.manual] (GLOSSARY).
  final RateKind kind;

  /// The day the rate is for.
  final CalendarDay effectiveDate;

  /// The day the rate was recorded or fetched.
  final CalendarDay recordedDate;

  /// [from] (a purchase amount in the purchase currency) in [to] (the
  /// repayment currency), rounded once to [to]'s smallest unit, half away
  /// from zero (ADR 0017). Never re-derives the rate.
  Money convert(Money from, String to) => rate.convert(from, to);

  @override
  bool operator ==(Object other) =>
      other is ExchangeRateSnapshot &&
      other.rate == rate &&
      other.kind == kind &&
      other.effectiveDate == effectiveDate &&
      other.recordedDate == recordedDate;

  @override
  int get hashCode => Object.hash(rate, kind, effectiveDate, recordedDate);
}
