import 'package:drift/drift.dart';

import '../domain/calendar_day.dart';
import '../domain/rate.dart';
import 'database.dart';
import 'rate_source.dart';

/// A rate, and whether it is for another day than the one asked for.
typedef RateLookup = ({Rate rate, bool stale});

/// Rates by date: cached in the local database, fetched from the [RateSource]
/// when missing, and still usable offline (ADR 0002, ADR 0017).
class RatesRepository {
  RatesRepository(this._db, this._source, this._clock);

  final AppDatabase _db;
  final RateSource _source;
  final DateTime Function() _clock;

  /// When today's rate for each pair was fetched in this run. A cached row for
  /// today is trusted for [_fresh] after that; a run that has not fetched it
  /// yet fetches it once.
  final _fetchedAt = <String, DateTime>{};
  static const _fresh = Duration(hours: 6);

  /// How many [to] one [from] bought on [day]. A day in the future counts as
  /// today, and today's rate is the latest one, fetched again when the cached
  /// one is over 6 hours old. With no network, the cached
  /// rate for the closest other day is returned with `stale` set. Null when
  /// there is neither.
  // shortcut: one direction per cached pair, never inverted from the other
  // direction, until a missing pair is common enough to matter.
  Future<RateLookup?> rate(String from, String to, CalendarDay day) async {
    final today = CalendarDay.of(_clock());
    final effective = day.toString().compareTo(today.toString()) > 0
        ? today
        : day;
    final cached =
        await (_db.select(_db.cachedRates)..where(
              (r) =>
                  r.base.equals(from) &
                  r.quote.equals(to) &
                  r.day.equals(effective.toString()),
            ))
            .getSingleOrNull();
    // A row that won't parse is a miss: fetch it again.
    final cachedRate = cached == null ? null : Rate.tryParse(cached.rate);
    final key = '$from>$to';
    final fetchedAt = _fetchedAt[key];
    final fresh =
        effective != today ||
        (fetchedAt != null && _clock().difference(fetchedAt) < _fresh);
    if (cachedRate != null && fresh) return (rate: cachedRate, stale: false);
    try {
      final fetched = await _source.fetch(
        base: from,
        quote: to,
        day: effective == today ? null : effective,
      );
      await _db
          .into(_db.cachedRates)
          .insertOnConflictUpdate(
            CachedRatesCompanion.insert(
              base: from,
              quote: to,
              day: effective.toString(),
              rate: fetched.toString(),
            ),
          );
      if (effective == today) _fetchedAt[key] = _clock();
      return (rate: fetched, stale: false);
    } on RateUnavailableException {
      final nearest = await _db
          .customSelect(
            'SELECT rate FROM cached_rates WHERE base = ? AND quote = ? '
            'ORDER BY ABS(julianday(day) - julianday(?)) LIMIT 1',
            variables: [
              Variable.withString(from),
              Variable.withString(to),
              Variable.withString(effective.toString()),
            ],
            readsFrom: {_db.cachedRates},
          )
          .getSingleOrNull();
      final old = nearest == null
          ? null
          : Rate.tryParse(nearest.read<String>('rate'));
      return old == null ? null : (rate: old, stale: true);
    }
  }

  /// The latest rate, for the Display Currency (ADR 0004).
  Future<RateLookup?> latest(String from, String to) =>
      rate(from, to, CalendarDay.of(_clock()));

  /// The Day's Rate to keep on an Entry in [from] paid on [day]: fetched, or
  /// stale when only another day's was cached. Null when there is no rate and
  /// the user has to type one.
  Future<DayRate?> dayRate(String from, String to, CalendarDay day) async {
    final lookup = await rate(from, to, day);
    return lookup == null
        ? null
        : DayRate(
            lookup.rate,
            to,
            lookup.stale ? RateKind.stale : RateKind.fetched,
          );
  }

  /// The newest cached rate of each currency into [to], with the day it is
  /// for. Reads the cache only and never fetches, so a list can show rates
  /// offline and instantly.
  Future<Map<String, ({Rate rate, CalendarDay day})>> cachedLatestTo(
    String to,
  ) async {
    final rows =
        await (_db.select(_db.cachedRates)
              ..where((r) => r.quote.equals(to))
              ..orderBy([(r) => OrderingTerm.asc(r.day)]))
            .get();
    final out = <String, ({Rate rate, CalendarDay day})>{};
    for (final r in rows) {
      final rate = Rate.tryParse(r.rate);
      // Oldest first, so a newer row replaces an older one; a bad row is a miss.
      if (rate != null) out[r.base] = (rate: rate, day: CalendarDay.parse(r.day));
    }
    return out;
  }
}
