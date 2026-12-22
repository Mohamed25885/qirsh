import 'calendar_day.dart';
import 'money.dart';

/// How a Coverage is counted (ADR 0001, ADR 0020).
enum CoverageUnit {
  /// The end date is left out: 2 to 6 December is 4 nights.
  nights,

  /// The end date is counted: 2 to 6 December is 5 days.
  days;

  /// Lodging is counted in Nights, everything else in Days.
  static CoverageUnit defaultFor({required bool lodging}) =>
      lodging ? nights : days;
}

/// One covered day and its part of the amount (ADR 0020).
typedef DaySpread = ({CalendarDay day, Money share});

/// The days an Expense is for, from [start] to [end] counted in [unit]. An
/// Expense without one covers only its Paid Date. Nights need at least one
/// night, Days at least one day.
final class Coverage {
  Coverage(this.start, this.end, this.unit) {
    final gap = start.daysUntil(end);
    if (gap < (unit == CoverageUnit.nights ? 1 : 0)) {
      throw ArgumentError('Coverage ends before it has a ${unit.name} unit');
    }
  }

  final CalendarDay start;
  final CalendarDay end;
  final CoverageUnit unit;

  /// The same dates counted in [other].
  Coverage withUnit(CoverageUnit other) => Coverage(start, end, other);

  /// How many Nights or Days it covers.
  int get count => start.daysUntil(end) + (unit == CoverageUnit.days ? 1 : 0);

  /// Each covered day, in order. A Night counts as the day it starts on.
  List<CalendarDay> get covered => [
    for (var i = 0; i < count; i++) start.plusDays(i),
  ];

  /// [total] split over [covered] in whole minor units. Every day gets the
  /// same share, except that the remainder goes one minor unit at a time to
  /// the first days, so the shares add up to [total] exactly (ADR 0020).
  List<DaySpread> spread(Money total) {
    if (total.minorUnits < 0) {
      throw ArgumentError.value(total, 'total', 'Must not be negative');
    }
    final n = count;
    final base = total.minorUnits ~/ n;
    final extra = total.minorUnits % n;
    return [
      for (var i = 0; i < n; i++)
        (
          day: start.plusDays(i),
          share: Money(base + (i < extra ? 1 : 0), total.currency),
        ),
    ];
  }

  /// [spread], for a [total] below zero too: a Refund takes away what the
  /// same amount spent would have added.
  List<DaySpread> spreadSigned(Money total) => total.minorUnits >= 0
      ? spread(total)
      : [
          for (final d in spread(-total)) (day: d.day, share: -d.share),
        ];

  @override
  bool operator ==(Object other) =>
      other is Coverage &&
      other.start == start &&
      other.end == end &&
      other.unit == unit;

  @override
  int get hashCode => Object.hash(start, end, unit);

  @override
  String toString() => 'Coverage($start to $end, ${unit.name})';
}
