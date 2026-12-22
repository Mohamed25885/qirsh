import 'calendar_day.dart';
import 'coverage.dart';
import 'entry.dart';
import 'entry_item.dart';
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
  }) {
    if (end < start) throw ArgumentError('A Trip ends before it starts');
  }

  final String id;
  final String name;

  /// Its first and last day, both part of the Trip.
  final CalendarDay start;
  final CalendarDay end;
  final Money budget;
  final List<String> currencies;

  int get days => start.daysUntil(end) + 1;

  bool covers(CalendarDay day) => start <= day && day <= end;

  bool overlaps(Trip other) => start <= other.end && other.start <= end;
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
  });

  final String entryId;
  final TripPart part;
  final Money amount;
  final CalendarDay day;

  /// The days it is for. A linked Refund has its Expense's.
  final Coverage? coverage;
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
