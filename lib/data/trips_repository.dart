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

  /// Saves a new Trip, or the changes to Trip [id], and returns its id. The
  /// Expenses [add] are put on it, and [remove] taken off it.
  /// Throws [TripOverlapException] when its days run into another Trip's.
  Future<String> save({
    String? id,
    required String name,
    required CalendarDay start,
    required CalendarDay end,
    required Money budget,
    required List<String> currencies,
    Set<String> add = const {},
    Set<String> remove = const {},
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
    for (final (ids, on) in [(add, trip.id), (remove, null)]) {
      for (final e in ids) {
        await _entries.update(e, trip: Value(on));
      }
    }
    return trip.id;
  });

  /// Deletes a Trip. Its Entries stay, on no Trip: they keep its id, so they
  /// are back on it if a Merge brings the Trip back.
  Future<void> delete(String id) => _db.transaction(() async {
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
          // A linked Refund takes away from the days its Expense was for.
          final source = byId[e.refundOfEntryId] ?? e;
          spends.add(
            TripSpend(
              entryId: e.id,
              part: tripPartOf(trip, e, byId),
              amount: e.type == EntryType.refund ? -value.money : value.money,
              day: source.paidDate,
              coverage: source.coverage,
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
