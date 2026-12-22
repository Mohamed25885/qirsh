import 'calendar_day.dart';
import 'coverage.dart';
import 'entry.dart';
import 'entry_item.dart';
import 'local_time.dart';
import 'money.dart';

/// A journey with a first day, a budget and the currencies used along the way
/// (ADR 0045). It may have no last day, and it has a Trip Budget, a Daily
/// Budget the user typed, or both in one currency (ADR 0049).
final class Trip {
  Trip({
    required this.id,
    required this.name,
    required this.start,
    this.end,
    this.budget,
    this.dailyBudget,
    this.currencies = const [],
    CalendarDay? endedOn,
  }) : endedOn = endedOn != null && endedOn < start ? null : endedOn {
    final end = this.end, daily = dailyBudget;
    if (end != null && end < start) {
      throw ArgumentError('A Trip ends before it starts');
    }
    if (daily == null && (budget == null || end == null)) {
      throw ArgumentError('Nothing to work out a Daily Budget from');
    }
    if (daily != null && budget != null && daily.currency != budget!.currency) {
      throw ArgumentError('Both budgets are in one currency');
    }
  }

  final String id;
  final String name;

  /// Its first and last day, both part of the Trip. With no last day it goes
  /// on until the user ends it.
  final CalendarDay start;
  final CalendarDay? end;

  /// The Trip Budget: what all of it may cost.
  final Money? budget;

  /// The Daily Budget the user typed. Null: it is worked out from [budget].
  final Money? dailyBudget;
  final List<String> currencies;

  /// The day the user ended it, dealing with the cash left; null until then.
  /// It may be before [end], or after it. Never before [start]: a Trip moved
  /// to later days is one to come again.
  final CalendarDay? endedOn;

  /// What the Trip is counted in: that of its budgets.
  String get currency => (budget ?? dailyBudget)!.currency;

  /// The days it was planned for: the Daily Pool is shared over these. Null
  /// with no last day.
  int? get days => end == null ? null : start.daysUntil(end!) + 1;

  /// The last day that was travelled, once it is over. Null while it has no
  /// last day.
  CalendarDay? get lastDay => _earlier(end, endedOn);

  static CalendarDay? _earlier(CalendarDay? a, CalendarDay? b) =>
      a == null || b != null && b < a ? b : a;

  /// Whether what is paid on [day] joins it. From the day it was ended on,
  /// the user is back to home life.
  bool covers(CalendarDay day) => start <= day && _upTo(day);

  /// The last day it takes up: another Trip may start the day after. Null
  /// when it takes up every day from its first.
  CalendarDay? get lastCovered => _earlier(end, endedOn?.plusDays(-1));

  bool _upTo(CalendarDay day) => lastCovered == null || day <= lastCovered!;

  bool overlaps(Trip other) =>
      _upTo(start) &&
      other._upTo(other.start) &&
      other._upTo(start) &&
      _upTo(other.start);

  bool isPast(CalendarDay today) =>
      endedOn != null || end != null && end! < today;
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
