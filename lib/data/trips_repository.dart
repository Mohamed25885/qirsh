import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../domain/calendar_day.dart';
import '../domain/entry.dart';
import '../domain/entry_item.dart';
import '../domain/hlc.dart';
import '../domain/money.dart';
import '../domain/trip.dart';
import 'database.dart';
import 'entries_repository.dart';
import 'rates_repository.dart';

const _uuid = Uuid();

/// The dates of a Trip run into another Trip's: only one is active at a time.
class TripOverlapException implements Exception {
  const TripOverlapException(this.other);

  final Trip other;

  @override
  String toString() => 'Overlaps the Trip ${other.name}';
}

Trip tripOfRow(TripRow r) => Trip(
  id: r.id,
  name: r.name,
  start: CalendarDay.parse(r.startDate),
  end: CalendarDay.parse(r.endDate),
  budget: Money(r.amount, r.currency),
  currencies: [
    for (final c in r.currencies.split(','))
      if (c.isNotEmpty) c,
  ],
);

/// Trips, and what they cost (ADR 0045).
class TripsRepository {
  TripsRepository(this._db, this._hlc, this._entries, this._rates);

  final AppDatabase _db;
  final HlcClock _hlc;
  final EntriesRepository _entries;
  final RatesRepository _rates;

  /// Every live Trip, the earliest first.
  Stream<List<Trip>> watchAll() =>
      liveTrips(_db)
          .watch()
          .map((rows) => [for (final r in rows) tripOfRow(r)]);

  /// Saves a new Trip, or the changes to Trip [id], and returns its id. Of the
  /// Expenses paid before it starts, exactly [preTrip] are on it afterwards.
  /// Throws [TripOverlapException] when its days run into another Trip's.
  Future<String> save({
    String? id,
    required String name,
    required CalendarDay start,
    required CalendarDay end,
    required Money budget,
    required List<String> currencies,
    Set<String> preTrip = const {},
  }) => _db.transaction(() async {
    final trip = Trip(
      id: id ?? _uuid.v4(),
      name: name.trim(),
      start: start,
      end: end,
      budget: budget,
      currencies: currencies,
    );
    if (trip.name.isEmpty) throw ArgumentError.value(name, 'name');
    if (budget.minorUnits <= 0) throw ArgumentError.value(budget, 'budget');
    final others = [for (final r in await liveTrips(_db).get()) tripOfRow(r)];
    if (id != null && !others.any((t) => t.id == id)) {
      throw ArgumentError.value(id, 'id');
    }
    for (final other in others) {
      if (other.id != trip.id && other.overlaps(trip)) {
        throw TripOverlapException(other);
      }
    }
    await _db
        .into(_db.trips)
        .insertOnConflictUpdate(
          TripsCompanion.insert(
            id: trip.id,
            hlc: _hlc.stamp(),
            name: trip.name,
            startDate: start.toString(),
            endDate: end.toString(),
            amount: budget.minorUnits,
            currency: budget.currency,
            currencies: currencies.join(','),
          ),
        );
    final before =
        await (_db.select(_db.entries)..where(
              (e) =>
                  e.tripId.equals(trip.id) &
                  e.deleted.not() &
                  e.status.equalsValue(EntryStatus.confirmed) &
                  e.type.equalsValue(EntryType.expense) &
                  e.paidDate.isSmallerThanValue(start.toString()),
            ))
            .get();
    final had = {for (final e in before) e.id};
    for (final e in had.difference(preTrip)) {
      await _entries.update(e, trip: const Value(null));
    }
    for (final e in preTrip.difference(had)) {
      await _entries.update(e, trip: Value(trip.id));
    }
    return trip.id;
  });

  /// Deletes a Trip. Its Entries stay, on no Trip.
  Future<void> delete(String id) => _db.transaction(() async {
    // A deleted Entry keeps its stamp: it says when it was deleted.
    for (final deleted in [false, true]) {
      await (_db.update(
        _db.entries,
      )..where((e) => e.tripId.equals(id) & e.deleted.equals(deleted))).write(
        EntriesCompanion(
          tripId: const Value(null),
          oneOff: const Value(false),
          hlc: deleted ? const Value.absent() : Value(_hlc.stamp()),
        ),
      );
    }
    await (_db.update(_db.trips)..where((t) => t.id.equals(id))).write(
      TripsCompanion(deleted: const Value(true), hlc: Value(_hlc.stamp())),
    );
  });

  /// What [trip] cost in [currency], updating live: its Confirmed Expenses
  /// and Refunds. Each is worth what it was on the day it was paid: what was
  /// paid in [currency] itself, else its own Day's Rate, else that day's
  /// rate. So the total of a past Trip doesn't move (ADR 0045).
  Stream<TripTotals> watchTotals(Trip trip, String currency) =>
      _entries.watchEntries().asyncMap((all) async {
        final byId = {for (final e in all) e.id: e};
        final own = [
          for (final e in all)
            if (e.tripId == trip.id &&
                (e.type == EntryType.expense || e.type == EntryType.refund))
              e,
        ];
        final values = await Future.wait([
          for (final e in own) valueOf(e, currency),
        ]);
        final spends = <TripSpend>[];
        var uncounted = 0;
        var approximate = false;
        for (final (i, e) in own.indexed) {
          final value = values[i];
          if (value == null) {
            uncounted++;
            continue;
          }
          approximate = approximate || value.stale;
          spends.add(
            TripSpend(
              entryId: e.id,
              part: tripPartOf(trip, e, byId),
              amount: e.type == EntryType.refund ? -value.money : value.money,
              day: e.paidDate,
              coverage: e.coverage,
            ),
          );
        }
        return TripTotals(
          currency,
          spends,
          uncounted: uncounted,
          approximate: approximate,
        );
      });

  /// Expenses on no Trip paid before [start], for the New Trip form: at most
  /// a year back, the latest first.
  Stream<List<EntryItem>> watchPreTripChoices(
    CalendarDay start, {
    String? tripId,
  }) => _entries.watchEntries().map(
    (all) => [
      for (final e in all)
        if (e.type == EntryType.expense &&
            e.paidDate < start &&
            (e.tripId == tripId && tripId != null ||
                e.tripId == null && e.paidDate >= start.plusDays(-365)))
          e,
    ],
  );

  /// What Entry [e] is worth in [currency], on the day it was paid.
  Future<({Money money, bool stale})?> valueOf(
    EntryItem e,
    String currency,
  ) async {
    final shown = e.shownIn(currency).amount;
    if (shown.currency == currency) return (money: shown, stale: false);
    // Through the Default Currency its own rate leads to, so the two totals
    // of a Trip agree, a typed rate included.
    final via = e.dayRate == null ? shown : e.shownIn(e.dayRate!.to).amount;
    final rate = await _rateOn(via.currency, currency, e.paidDate);
    return rate == null
        ? null
        : (money: rate.rate.convert(via, currency), stale: rate.stale);
  }

  final _asked = <String, ({Future<RateLookup?> rate, DateTime at})>{};

  /// One question per pair and day, however many Entries share it; asked
  /// again after a while when the answer was only another day's rate.
  Future<RateLookup?> _rateOn(String from, String to, CalendarDay day) async {
    final key = '$from>$to $day';
    final known = _asked[key];
    if (known != null) {
      final answer = await known.rate;
      if (answer != null && !answer.stale ||
          _hlc.now.difference(known.at) < const Duration(minutes: 10)) {
        return answer;
      }
    }
    final rate = _rates.rate(from, to, day);
    _asked[key] = (rate: rate, at: _hlc.now);
    return rate;
  }
}
