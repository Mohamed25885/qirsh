import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/database.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/data/rates_repository.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/rate.dart';

import '../helpers.dart';

void main() {
  late FakeRateSource source;
  final today = CalendarDay(2026, 12, 12); // FakeClock's day
  final past = CalendarDay(2026, 12, 1);

  setUp(() {
    source = FakeRateSource()..rates['USD>EGP'] = '54.2';
  });

  Future<T> run<T>(Future<T> Function(RatesRepository r) f) async {
    final c = makeContainer(rates: source);
    return f(c.read(ratesRepositoryProvider));
  }

  test(
    'fetches a rate for a past day, then serves it from the cache',
    () async {
      await run((r) async {
        final first = (await r.rate('USD', 'EGP', past))!;
        expect(first.rate.toString(), '54.2');
        expect(first.stale, isFalse);
        source.offline = true;
        final again = (await r.rate('USD', 'EGP', past))!;
        expect(again.rate.toString(), '54.2');
        expect(again.stale, isFalse);
        expect(source.calls, ['USD>EGP@2026-12-01']);
      });
    },
  );

  test('today and later days ask for the latest rate', () async {
    await run((r) async {
      await r.rate('USD', 'EGP', today);
      await r.latest('USD', 'EGP');
      await r.rate('USD', 'EGP', CalendarDay(2027, 1, 5));
      expect(source.calls, ['USD>EGP@latest']);
    });
  });

  test("today's rate is fetched again after 6 hours", () async {
    final clock = FakeClock();
    final c = makeContainer(clock: clock, rates: source);
    final r = c.read(ratesRepositoryProvider);
    expect((await r.latest('USD', 'EGP'))!.rate.toString(), '54.2');
    source.rates['USD>EGP'] = '55';
    clock.now = clock.now.add(const Duration(hours: 5));
    expect((await r.latest('USD', 'EGP'))!.rate.toString(), '54.2');
    clock.now = clock.now.add(const Duration(hours: 2));
    expect((await r.latest('USD', 'EGP'))!.rate.toString(), '55');
    // Offline after that, the last one is still used, marked older.
    source.offline = true;
    clock.now = clock.now.add(const Duration(hours: 7));
    final old = (await r.latest('USD', 'EGP'))!;
    expect(old.rate.toString(), '55');
    expect(old.stale, isTrue);
  });

  test('offline, the closest cached rate is used and marked stale', () async {
    await run((r) async {
      await r.rate('USD', 'EGP', past);
      source.offline = true;
      final lookup = (await r.rate('USD', 'EGP', CalendarDay(2026, 12, 9)))!;
      expect(lookup.rate.toString(), '54.2');
      expect(lookup.stale, isTrue);
    });
  });

  test('offline with nothing cached there is no rate', () async {
    await run((r) async {
      source.offline = true;
      expect(await r.rate('USD', 'EGP', past), isNull);
      expect(await r.latest('USD', 'EGP'), isNull);
    });
  });

  test('a rate is for one direction only', () async {
    await run((r) async {
      await r.rate('USD', 'EGP', past);
      source.offline = true;
      expect(await r.rate('EGP', 'USD', past), isNull);
    });
  });

  test('dayRate says fetched, stale or nothing', () async {
    await run((r) async {
      expect((await r.dayRate('USD', 'EGP', past))!.kind, RateKind.fetched);
      source.offline = true;
      expect(
        (await r.dayRate('USD', 'EGP', CalendarDay(2026, 12, 3)))!.kind,
        RateKind.stale,
      );
      expect(await r.dayRate('EUR', 'EGP', past), isNull);
    });
  });

  test('a cached row that will not parse is refetched, not a crash', () async {
    final c = makeContainer(rates: source);
    final db = c.read(databaseProvider);
    final r = c.read(ratesRepositoryProvider);
    await db
        .into(db.cachedRates)
        .insert(
          CachedRatesCompanion.insert(
            base: 'USD',
            quote: 'EGP',
            day: past.toString(),
            rate: 'garbage',
          ),
        );
    expect((await r.rate('USD', 'EGP', past))!.rate.toString(), '54.2');
    // And as the nearest stale row, it is skipped, not thrown on.
    await db.delete(db.cachedRates).go();
    await db
        .into(db.cachedRates)
        .insert(
          CachedRatesCompanion.insert(
            base: 'USD',
            quote: 'EGP',
            day: past.toString(),
            rate: 'garbage',
          ),
        );
    source.offline = true;
    expect(await r.rate('USD', 'EGP', CalendarDay(2026, 12, 3)), isNull);
  });

  group('every currency (#180)', () {
    late FakeClock clock;
    late ProviderContainer c;
    late RatesRepository r;

    setUp(() {
      // As many as a real answer has, so the day counts as fetched.
      source.all['EGP'] = {
        for (final code in Money.currencies)
          if (code != 'EGP') code: '0.5',
        'USD': '0.02',
      };
      clock = FakeClock();
      c = makeContainer(clock: clock, rates: source);
      r = c.read(ratesRepositoryProvider);
    });

    Future<List<CachedRate>> rows() {
      final db = c.read(databaseProvider);
      return db.select(db.cachedRates).get();
    }

    test('are fetched once a day and shown the other way round', () async {
      await r.refreshAll('EGP');
      await r.refreshAll('EGP');
      expect(source.allCalls, ['EGP']);
      final shown = await r.cachedLatestTo('EGP');
      expect(shown.length, Money.currencies.length - 1);
      expect(shown['USD']!.rate.toString(), '50');
      expect(shown['USD']!.day, today);

      clock.now = clock.now.add(const Duration(days: 1));
      await r.refreshAll('EGP');
      expect(source.allCalls, ['EGP', 'EGP']);
    });

    test('a few rates fetched today do not count as all of them', () async {
      source.rates['EGP>USD'] = '0.02';
      await r.latest('EGP', 'USD');
      await r.refreshAll('EGP');
      expect(source.allCalls, ['EGP']);
    });

    test('are asked for once when Qirsh comes back mid-way', () async {
      await Future.wait([r.refreshAll('EGP'), r.refreshAll('EGP')]);
      expect(source.allCalls, ['EGP']);
    });

    test('offline keeps the old ones, and tries again later', () async {
      await r.refreshAll('EGP');
      clock.now = clock.now.add(const Duration(days: 1));
      source.offline = true;
      await r.refreshAll('EGP');
      expect((await r.cachedLatestTo('EGP'))['USD']!.day, today);
      source.offline = false;
      await r.refreshAll('EGP');
      expect((await r.cachedLatestTo('EGP'))['USD']!.day, isNot(today));
    });

    test('a rate fetched for the pair itself wins over an inverted one of the '
        'same day, not over a newer one', () async {
      await r.latest('USD', 'EGP');
      await r.refreshAll('EGP');
      expect((await r.cachedLatestTo('EGP'))['USD']!.rate.toString(), '54.2');
      clock.now = clock.now.add(const Duration(days: 1));
      await r.refreshAll('EGP');
      expect((await r.cachedLatestTo('EGP'))['USD']!.rate.toString(), '50');
    });

    test("an Entry's Day's Rate is never an inverted one", () async {
      await r.refreshAll('EGP');
      source.offline = true;
      expect(await r.dayRate('GBP', 'EGP', today), isNull);
    });

    test("older days' rates go, but not those of the user's own currencies, "
        'or another base', () async {
      await c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP');
      await c.read(settingsRepositoryProvider).setDisplayCurrency('USD');
      // A Trip's Budget currency, with no Account in it: its totals use the
      // rate of each past day.
      await c
          .read(tripsRepositoryProvider)
          .save(
            name: 'Vietnam',
            start: past,
            end: today,
            budget: Money(100000, 'THB'),
            currencies: ['THB'],
          );
      await r.latest('USD', 'EGP');
      await r.refreshAll('EGP');
      clock.now = clock.now.add(const Duration(days: 1));
      await r.refreshAll('EGP');
      final old = (await rows()).where((x) => x.day == '$today');
      expect(old.map((x) => '${x.base}>${x.quote}').toSet(), {
        'USD>EGP',
        'EGP>USD',
        'EGP>THB',
      });
    });
  });
}
