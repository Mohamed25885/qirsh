import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../domain/calendar_day.dart';
import '../domain/entry.dart';
import '../domain/entry_item.dart';
import '../domain/hlc.dart';
import '../domain/money.dart';
import '../domain/rate.dart';
import '../domain/trip.dart';
import 'accounts_repository.dart';
import 'database.dart';
import 'entries_repository.dart';
import 'goals_repository.dart';
import 'rate_source.dart';
import 'rates_repository.dart';

const _uuid = Uuid();

/// The dates of a Trip run into another Trip's: only one is active at a time.
class TripOverlapException implements Exception {
  const TripOverlapException(this.other);

  final Trip other;

  @override
  String toString() => 'Overlaps the Trip ${other.name}';
}

/// What to do with a Cash Wallet's money when its Trip ends.
sealed class Leftover {
  const Leftover(this.walletId, this.title);

  final String walletId;

  /// The new Entry's Title.
  final String title;
}

/// A One-off Expense of all that is left: money that won't come back.
/// [dayRate] is a rate the user typed.
final class WriteOff extends Leftover {
  const WriteOff(
    super.walletId,
    super.title, {
    required this.categoryId,
    this.dayRate,
  });

  final String categoryId;
  final DayRate? dayRate;
}

/// An Exchange of all that is left into [toAccountId], for [received].
final class ConvertBack extends Leftover {
  const ConvertBack(
    super.walletId,
    super.title, {
    required this.toAccountId,
    required this.received,
  });

  final String toAccountId;
  final Money received;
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
  /// Expenses [add] are put on it, and [remove] taken off it. It needs a
  /// [budget] or a [dailyBudget], and with no [end] the [dailyBudget].
  /// Throws [TripOverlapException] when its days run into another Trip's.
  /// Goal [goalId], if any, is then for this Trip.
  Future<String> save({
    String? id,
    required String name,
    required CalendarDay start,
    CalendarDay? end,
    Money? budget,
    Money? dailyBudget,
    required List<String> currencies,
    Set<String> add = const {},
    Set<String> remove = const {},
    String? goalId,
  }) => _db.transaction(() async {
    final others = [for (final r in await liveTrips(_db).get()) tripOfRow(r)];
    final trip = Trip(
      id: id ?? _uuid.v4(),
      name: name.trim(),
      start: start,
      end: end,
      budget: budget,
      dailyBudget: dailyBudget,
      currencies: currencies,
      endedOn: others.where((t) => t.id == id).firstOrNull?.endedOn,
    );
    if (trip.name.isEmpty) throw ArgumentError.value(name, 'name');
    for (final amount in [?budget, ?dailyBudget]) {
      if (amount.minorUnits <= 0) throw ArgumentError.value(amount, 'budget');
    }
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
            endDate: Value(end?.toString()),
            amount: Value(budget?.minorUnits),
            dailyAmount: Value(dailyBudget?.minorUnits),
            currency: trip.currency,
            currencies: currencies.join(','),
            endedOn: Value(trip.endedOn?.toString()),
          ),
        );
    for (final (ids, on) in [(add, trip.id), (remove, null)]) {
      for (final e in ids) {
        await _entries.update(e, trip: Value(on));
      }
    }
    if (goalId != null) {
      await GoalsRepository(_db, _hlc).link(goalId, (tripId: trip.id));
    }
    return trip.id;
  });

  /// Ends Trip [id] on [day], doing with the cash left what [leftovers] says;
  /// a wallet not in it is kept as it is. All of it is saved, or nothing
  /// (ADR 0047).
  Future<void> end(
    String id, {
    required CalendarDay day,
    List<Leftover> leftovers = const [],
  }) async {
    // The network is never used inside a transaction, so rates come first.
    final rates = {
      for (final left in leftovers)
        if (left is WriteOff)
          left.walletId: left.dayRate ?? await _writeOffRate(left, day),
    };
    await _db.transaction(() => _end(id, day, leftovers, rates));
  }

  Future<DayRate?> _writeOffRate(WriteOff left, CalendarDay day) async {
    final wallet = await (_db.select(
      _db.accounts,
    )..where((a) => a.id.equals(left.walletId))).getSingle();
    final home = (await _db.select(_db.appSettings).getSingle())
        .defaultCurrency;
    if (wallet.currency == home) return null;
    return await _rates.dayRate(wallet.currency, home, day) ??
        (throw RateUnavailableException(from: wallet.currency, to: home));
  }

  Future<void> _end(
    String id,
    CalendarDay day,
    List<Leftover> leftovers,
    Map<String, DayRate?> rates,
  ) async {
    final accounts = AccountsRepository(_db, _hlc);
    // What the user saw, before any of it moves from one into another.
    final balances = {
      for (final left in leftovers)
        left.walletId: await accounts.balanceOf(left.walletId),
    };
    for (final left in leftovers) {
      final balance = balances[left.walletId]!;
      switch (left) {
        case WriteOff(:final title, :final categoryId):
          await _entries.logExpense(
            title: title,
            accountId: left.walletId,
            amount: balance,
            categoryId: categoryId,
            paidDate: day,
            // Often done back home, which isn't where the cash was for.
            timeNow: false,
            dayRate: rates[left.walletId],
            trip: Value(id),
            oneOff: true,
          );
        case ConvertBack(:final title, :final toAccountId, :final received):
          await _entries.logExchange(
            title: title,
            fromAccountId: left.walletId,
            toAccountId: toAccountId,
            sent: balance,
            received: received,
            paidDate: day,
            trip: Value(id),
          );
      }
    }
    await _setEnded(id, day);
  }

  /// Takes back [end] for a Trip whose days aren't over: it is active again.
  /// What was done with the cash stays. Throws [TripOverlapException] when
  /// another Trip has taken its days since.
  Future<void> resume(String id) => _db.transaction(() async {
    final trips = [for (final r in await liveTrips(_db).get()) tripOfRow(r)];
    final trip = trips.firstWhere((t) => t.id == id);
    final open = Trip(
      id: trip.id,
      name: trip.name,
      start: trip.start,
      end: trip.end,
      budget: trip.budget,
      dailyBudget: trip.dailyBudget,
    );
    for (final other in trips) {
      if (other.id != id && other.overlaps(open)) {
        throw TripOverlapException(other);
      }
    }
    await _setEnded(id, null);
  });

  Future<void> _setEnded(String id, CalendarDay? day) =>
      (_db.update(_db.trips)..where((t) => t.id.equals(id))).write(
        TripsCompanion(
          endedOn: Value(day?.toString()),
          hlc: Value(_hlc.stamp()),
        ),
      );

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
              categoryId: source.categoryId,
              localTime: source.localTime,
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
