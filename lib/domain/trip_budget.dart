import 'dart:math';

import 'calendar_day.dart';
import 'money.dart';
import 'trip.dart';

/// Day-to-day spending on each day of [trip], in the currency of [totals]:
/// multi-day Expenses are spread over their Coverage. A share outside the
/// days travelled counts on the nearest one, so the days always add up to
/// what was spent.
List<Money> dailySpending(Trip trip, TripTotals totals) {
  final days = List.filled(trip.length, 0);
  void add(CalendarDay day, int minor) =>
      days[trip.start.daysUntil(day).clamp(0, trip.length - 1)] += minor;
  for (final s in totals.spends) {
    if (s.part != TripPart.daily) continue;
    final coverage = s.coverage;
    if (coverage == null) {
      add(s.day, s.amount.minorUnits);
      continue;
    }
    // Coverage spreads what was spent; a Refund is that, taken away.
    final back = s.amount.minorUnits < 0;
    for (final d in coverage.spread(back ? -s.amount : s.amount)) {
      add(d.day, back ? -d.share.minorUnits : d.share.minorUnits);
    }
  }
  return [for (final d in days) Money(d, totals.currency)];
}

/// Where a Trip stands on [today], in the currency of [totals] (the Trip
/// Budget's): the Daily Pool, the Daily Budget, and how far over or under it
/// is so far (ADR 0046).
final class TripBudget {
  TripBudget(this.trip, this.totals, CalendarDay today)
    : dayNumber = (trip.start.daysUntil(today) + 1).clamp(1, trip.length) {
    if (totals.currency != trip.budget.currency) {
      throw ArgumentError.value(totals.currency, 'totals');
    }
  }

  final Trip trip;
  final TripTotals totals;

  /// 1 on the first day.
  final int dayNumber;

  Money _money(int minor) => Money(minor, totals.currency);

  /// What isn't day-to-day: Pre-trip Expenses and One-offs.
  late final Money setAside = _money(
    totals.of(TripPart.preTrip).minorUnits +
        totals.of(TripPart.oneOff).minorUnits,
  );

  /// The Daily Pool. Below zero when those alone went over the Trip Budget.
  late final Money pool = _money(trip.budget.minorUnits - setAside.minorUnits);

  /// The Daily Pool over the Trip's days, rounded down. The same every day.
  late final Money dailyBudget = _money(
    max(pool.minorUnits, 0) ~/ trip.days,
  );

  /// Day-to-day spending on each day of the Trip.
  late final List<Money> spentOn = dailySpending(trip, totals);

  Money get spentToday => spentOn[dayNumber - 1];

  /// What is left of today's Daily Budget; below zero when over it.
  late final Money leftToday = _money(
    dailyBudget.minorUnits - max(spentToday.minorUnits, 0),
  );

  /// Day-to-day spending up to and including today.
  late final Money spentToDate = _money(
    spentOn.take(dayNumber).fold(0, (sum, m) => sum + m.minorUnits),
  );

  Money get dailyAverage => _money(spentToDate.minorUnits ~/ dayNumber);

  /// What the Daily Pool still holds: all that was paid is out of it, days to
  /// come included.
  late final Money poolLeft = _money(
    pool.minorUnits - totals.of(TripPart.daily).minorUnits,
  );

  // From the pool itself, so what the Daily Budget rounds off isn't lost.
  // A pool already below zero is over in full from the first day.
  late final int _balance =
      (pool.minorUnits < 0
          ? pool.minorUnits
          : pool.minorUnits * dayNumber ~/ trip.days) -
      spentToDate.minorUnits;

  /// How far under the Daily Budget the Trip is so far, today's included.
  Money get saved => _money(max(_balance, 0));

  /// How far over it is so far.
  Money get over => _money(max(-_balance, 0));

  int get daysAfterToday => trip.days - dayNumber;

  /// Catch-up: what to spend a day over the [days] after today to be back on
  /// track by then, rounded down. Null when the Trip isn't over, when it has
  /// fewer days left, or when it would leave nothing to spend.
  Money? catchUp(int days) {
    if (over.minorUnits == 0 || days < 1 || days > daysAfterToday) return null;
    final daily =
        (dailyBudget.minorUnits * days - over.minorUnits) ~/ days;
    return daily <= 0 ? null : _money(daily);
  }

  /// The fewest days a Catch-up takes; null when there is none.
  int? get minCatchUpDays {
    for (var n = 1; n <= daysAfterToday; n++) {
      if (catchUp(n) != null) return n;
    }
    return null;
  }
}
