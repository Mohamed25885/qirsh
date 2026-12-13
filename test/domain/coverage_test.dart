import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/coverage.dart';
import 'package:qirsh/domain/money.dart';

CalendarDay d(int y, int m, int day) => CalendarDay(y, m, day);

void main() {
  group('counting', () {
    // name, start, end, unit, expected count
    final table = <(String, CalendarDay, CalendarDay, CoverageUnit, int)>[
      ('a few days', d(2026, 12, 2), d(2026, 12, 6), CoverageUnit.nights, 4),
      ('a few days', d(2026, 12, 2), d(2026, 12, 6), CoverageUnit.days, 5),
      (
        'a single night',
        d(2026, 12, 2),
        d(2026, 12, 3),
        CoverageUnit.nights,
        1,
      ),
      ('a single Day', d(2026, 12, 2), d(2026, 12, 2), CoverageUnit.days, 1),
      (
        'a month boundary',
        d(2026, 1, 30),
        d(2026, 2, 2),
        CoverageUnit.nights,
        3,
      ),
      ('a month boundary', d(2026, 1, 30), d(2026, 2, 2), CoverageUnit.days, 4),
      (
        'a year boundary',
        d(2026, 12, 30),
        d(2027, 1, 2),
        CoverageUnit.nights,
        3,
      ),
      ('a year boundary', d(2026, 12, 30), d(2027, 1, 2), CoverageUnit.days, 4),
      ('a leap day', d(2028, 2, 28), d(2028, 3, 1), CoverageUnit.nights, 2),
      ('a leap day', d(2028, 2, 28), d(2028, 3, 1), CoverageUnit.days, 3),
      ('no leap day', d(2026, 2, 28), d(2026, 3, 1), CoverageUnit.nights, 1),
      ('no leap day', d(2026, 2, 28), d(2026, 3, 1), CoverageUnit.days, 2),
    ];
    for (final (name, start, end, unit, count) in table) {
      test('$name: $start to $end in ${unit.name} is $count', () {
        final c = Coverage(start, end, unit);
        expect(c.count, count);
        expect(c.covered, hasLength(count));
        expect(c.covered.first, start);
        // Nights leave the end date out, Days keep it.
        expect(
          c.covered.last,
          unit == CoverageUnit.nights ? end.plusDays(-1) : end,
        );
      });
    }
  });

  test('a stay needs at least one night and the end can not be earlier', () {
    expect(
      () => Coverage(d(2026, 12, 2), d(2026, 12, 2), CoverageUnit.nights),
      throwsArgumentError,
    );
    expect(
      () => Coverage(d(2026, 12, 3), d(2026, 12, 2), CoverageUnit.days),
      throwsArgumentError,
    );
  });

  test('switching the unit keeps the dates', () {
    final nights = Coverage(
      d(2026, 12, 2),
      d(2026, 12, 6),
      CoverageUnit.nights,
    );
    expect(nights.withUnit(CoverageUnit.days).count, 5);
    expect(nights.withUnit(CoverageUnit.days).end, d(2026, 12, 6));
  });

  test('lodging defaults to Nights and everything else to Days', () {
    expect(CoverageUnit.defaultFor(lodging: true), CoverageUnit.nights);
    expect(CoverageUnit.defaultFor(lodging: false), CoverageUnit.days);
  });

  group('spread', () {
    int sum(List<({CalendarDay day, Money share})> s) =>
        s.fold(0, (a, e) => a + e.share.minorUnits);

    test('an even split gives every day the same share', () {
      final c = Coverage(d(2026, 12, 2), d(2026, 12, 6), CoverageUnit.nights);
      final s = c.spread(Money(40000, 'EGP'));
      expect(s.map((e) => e.share.minorUnits), [10000, 10000, 10000, 10000]);
      expect(s.map((e) => e.day), c.covered);
    });

    test('the remainder goes one minor unit at a time to the first days', () {
      final c = Coverage(d(2026, 12, 2), d(2026, 12, 6), CoverageUnit.days);
      final s = c.spread(Money(10001, 'EGP')); // 5 days
      expect(s.map((e) => e.share.minorUnits), [2001, 2000, 2000, 2000, 2000]);
      final t = c.spread(Money(10004, 'EGP'));
      expect(t.map((e) => e.share.minorUnits), [2001, 2001, 2001, 2001, 2000]);
      expect(sum(t), 10004);
    });

    test('a 0-decimal currency never loses a unit', () {
      final c = Coverage(d(2026, 12, 2), d(2026, 12, 5), CoverageUnit.nights);
      final s = c.spread(Money(100, 'VND')); // 3 nights
      expect(s.map((e) => e.share.minorUnits), [34, 33, 33]);
      expect(s.every((e) => e.share.currency == 'VND'), isTrue);
    });

    test('a 3-decimal currency never loses a unit', () {
      final c = Coverage(d(2026, 12, 2), d(2026, 12, 9), CoverageUnit.nights);
      final s = c.spread(Money(1000, 'KWD')); // 7 nights
      expect(sum(s), 1000);
      expect(s.map((e) => e.share.minorUnits), [
        143,
        143,
        143,
        143,
        143,
        143,
        142,
      ]);
    });

    test('a single night gets the whole amount', () {
      final c = Coverage(d(2026, 12, 2), d(2026, 12, 3), CoverageUnit.nights);
      expect(c.spread(Money(12345, 'EGP')).single.share, Money(12345, 'EGP'));
    });

    test('fewer minor units than days still add up', () {
      final c = Coverage(d(2026, 12, 2), d(2026, 12, 6), CoverageUnit.days);
      final s = c.spread(Money(3, 'EGP'));
      expect(s.map((e) => e.share.minorUnits), [1, 1, 1, 0, 0]);
    });

    test('across a year boundary and a leap day the shares add up', () {
      for (final c in [
        Coverage(d(2026, 12, 30), d(2027, 1, 2), CoverageUnit.days),
        Coverage(d(2028, 2, 28), d(2028, 3, 1), CoverageUnit.nights),
      ]) {
        final s = c.spread(Money(99999, 'EGP'));
        expect(sum(s), 99999);
        expect(s.map((e) => e.day), c.covered);
      }
    });

    test('a negative amount is refused', () {
      final c = Coverage(d(2026, 12, 2), d(2026, 12, 6), CoverageUnit.days);
      expect(() => c.spread(Money(-1, 'EGP')), throwsArgumentError);
    });
  });
}
