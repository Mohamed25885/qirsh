import 'calendar_day.dart';
import 'coverage.dart';
import 'entry.dart';
import 'entry_item.dart';
import 'local_time.dart';
import 'money.dart';

/// A journey with a date range, a Trip Budget and the currencies used along
/// the way (ADR 0045).
final class Trip {
  Trip({
    required this.id,
    required this.name,
    required this.start,
    required this.end,
    required this.budget,
    this.currencies = const [],
    CalendarDay? endedOn,
  }) : endedOn = endedOn != null && endedOn < start ? null : endedOn {
    if (end < start) throw ArgumentError('A Trip ends before it starts');
  }

  final String id;
  final String name;

  /// Its first and last day, both part of the Trip.
  final CalendarDay start;
  final CalendarDay end;
  final Money budget;
  final List<String> currencies;

  /// The day the user ended it, dealing with the cash left; null until then.
  /// It may be before [end], or after it. Never before [start]: a Trip moved
  /// to later days is one to come again.
  final CalendarDay? endedOn;

  /// The days it was planned for: the Daily Pool is shared over these.
  int get days => start.daysUntil(end) + 1;

  /// The last day that was travelled, once it is over.
  CalendarDay get lastDay {
    final ended = endedOn;
    return ended == null || end < ended ? end : ended;
  }

  /// The days that were travelled, up to [lastDay].
  int get length => start.daysUntil(lastDay) + 1;

  /// Whether what is paid on [day] joins it. From the day it was ended on,
  /// the user is back to home life.
  bool covers(CalendarDay day) => start <= day && day <= lastCovered;

  /// The last day it takes up: another Trip may start the day after.
  CalendarDay get lastCovered {
    final ended = endedOn;
    return ended == null || end < ended ? end : ended.plusDays(-1);
  }

  bool overlaps(Trip other) {
    final last = lastCovered, otherLast = other.lastCovered;
    return start <= last &&
        other.start <= otherLast &&
        start <= otherLast &&
        other.start <= last;
  }

  bool isPast(CalendarDay today) => endedOn != null || end < today;
}

/// The Trip whose days include [day], if any.
Trip? tripOn(List<Trip> trips, CalendarDay day) =>
    trips.where((t) => t.covers(day)).firstOrNull;

/// Which part of a Trip an Expense belongs to. Only [daily] is paid from the
/// Daily Pool.
enum TripPart { preTrip, oneOff, daily }

/// One Expense of a Trip in one currency, or a Refund with a negative
/// [amount].
final class TripSpend {
  const TripSpend({
    required this.entryId,
    required this.part,
    required this.amount,
    required this.day,
    this.coverage,
    this.categoryId,
    this.localTime,
  });

  final String entryId;
  final TripPart part;
  final Money amount;
  final CalendarDay day;

  /// The days it is for. A linked Refund has its Expense's, and so its
  /// Category.
  final Coverage? coverage;
  final String? categoryId;

  /// When and where it was paid, when known.
  final LocalTime? localTime;
}

/// The part of [trip] that [e] belongs to. A Refund goes where the Expense it
/// is linked to went, found in [byId], so it never lowers the wrong figure.
TripPart tripPartOf(Trip trip, EntryItem e, Map<String, EntryItem> byId) {
  final of = e.type == EntryType.refund ? byId[e.refundOfEntryId] ?? e : e;
  if (of.paidDate < trip.start) return TripPart.preTrip;
  return of.oneOff ? TripPart.oneOff : TripPart.daily;
}

/// What a Trip has cost in [currency].
final class TripTotals {
  const TripTotals(
    this.currency,
    this.spends, {
    this.uncounted = 0,
    this.approximate = false,
  });

  final String currency;
  final List<TripSpend> spends;

  /// Entries with no rate into [currency] to hand: said, never hidden.
  final int uncounted;

  /// Whether a rate of another day had to be used.
  final bool approximate;

  Money get total =>
      Money(spends.fold(0, (sum, s) => sum + s.amount.minorUnits), currency);

  Money of(TripPart part) => Money(
    spends
        .where((s) => s.part == part)
        .fold(0, (sum, s) => sum + s.amount.minorUnits),
    currency,
  );
}
