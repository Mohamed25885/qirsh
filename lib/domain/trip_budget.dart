import 'dart:math';

import 'calendar_day.dart';
import 'money.dart';
import 'trip.dart';

/// How many days a Catch-up is over at most on a Trip with no last day.
const openCatchUpDays = 14;

/// Day-to-day spending on each day of [trip], in the currency of [totals]:
/// multi-day Expenses are spread over their Coverage. A share outside the
/// days travelled counts on the nearest one, so the days always add up to
/// what was spent. With no last day they go up to [today], or to the last
/// one something is already paid for.
List<Money> dailySpending(Trip trip, TripTotals totals, CalendarDay today) {
  final shares = <(CalendarDay, int)>[
    for (final s in totals.spends)
      if (s.part == TripPart.daily)
        if (s.coverage case final coverage?)
          for (final d in coverage.spreadSigned(s.amount))
            (d.day, d.share.minorUnits)
        else
          (s.day, s.amount.minorUnits),
  ];
  final last =
      trip.lastDay ??
      [trip.start, today, for (final (day, _) in shares) day].reduce(
        (a, b) => a < b ? b : a,
      );
  final days = List.filled(trip.start.daysUntil(last) + 1, 0);
  for (final (day, minor) in shares) {
    days[trip.start.daysUntil(day).clamp(0, days.length - 1)] += minor;
  }
  return [for (final d in days) Money(d, totals.currency)];
}

/// Where a Trip stands on [today], in the currency of [totals] (its own): the
/// Daily Pool, the Daily Budget, and how far over or under it is so far
/// (ADR 0046, 0049).
final class TripBudget {
  TripBudget(this.trip, this.totals, CalendarDay today)
    : spentOn = dailySpending(trip, totals, today) {
    dayNumber = (trip.start.daysUntil(today) + 1).clamp(1, spentOn.length);
    if (totals.currency != trip.currency) {
      throw ArgumentError.value(totals.currency, 'totals');
    }
  }

  final Trip trip;
  final TripTotals totals;

  /// 1 on the first day.
  late final int dayNumber;

  String get currency => totals.currency;

  Money _money(int minor) => Money(minor, totals.currency);

  /// What isn't day-to-day: Pre-trip Expenses and One-offs.
  late final Money setAside = _money(
    totals.of(TripPart.preTrip).minorUnits +
        totals.of(TripPart.oneOff).minorUnits,
  );

  /// The Daily Pool. Below zero when those alone went over the Trip Budget;
  /// null without one.
  late final Money? pool = trip.budget == null
      ? null
      : _money(trip.budget!.minorUnits - setAside.minorUnits);

  /// The one the user typed, else the Daily Pool over the Trip's days, rounded
  /// down. The same every day.
  late final Money dailyBudget =
      trip.dailyBudget ?? _money(max(pool!.minorUnits, 0) ~/ trip.days!);

  /// Day-to-day spending on each day of the Trip.
  final List<Money> spentOn;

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
  /// come included. Null without a Trip Budget.
  late final Money? poolLeft = pool == null
      ? null
      : _money(pool!.minorUnits - totals.of(TripPart.daily).minorUnits);

  // A typed Daily Budget is all there is to it. Else from the pool itself, so
  // what the Daily Budget rounds off isn't lost, and a pool already below zero
  // is over in full from the first day.
  late final int _balance =
      switch ((trip.dailyBudget, pool)) {
        (final daily?, _) => daily.minorUnits * dayNumber,
        (_, final pool?) when pool.minorUnits < 0 => pool.minorUnits,
        _ => pool!.minorUnits * dayNumber ~/ trip.days!,
      } -
      spentToDate.minorUnits;

  /// How far under the Daily Budget the Trip is so far, today's included.
  Money get saved => _money(max(_balance, 0));

  /// How far over it is so far.
  Money get over => _money(max(-_balance, 0));

  /// The most days a Catch-up may be over: all those left.
  int get daysAfterToday =>
      trip.days == null ? openCatchUpDays : trip.days! - dayNumber;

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
