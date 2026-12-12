import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/database.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/data/rates_repository.dart';
import 'package:qirsh/domain/calendar_day.dart';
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
}
