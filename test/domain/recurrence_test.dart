import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/recurrence.dart';

CalendarDay d(int y, int m, int day) => CalendarDay(y, m, day);

void main() {
  group('the k-th occurrence', () {
    // start, recurrence, k, expected. Months keep the start's day of the
    // month and clamp it, never drifting down after a short month.
    final table = <(CalendarDay, Recurrence, int, CalendarDay)>[
      (
        d(2026, 1, 31),
        const Recurrence(RecurrenceUnit.months),
        0,
        d(2026, 1, 31),
      ),
      (
        d(2026, 1, 31),
        const Recurrence(RecurrenceUnit.months),
        1,
        d(2026, 2, 28),
      ),
      (
        d(2026, 1, 31),
        const Recurrence(RecurrenceUnit.months),
        2,
        d(2026, 3, 31),
      ),
      (
        d(2026, 1, 31),
        const Recurrence(RecurrenceUnit.months),
        3,
        d(2026, 4, 30),
      ),
      (
        d(2028, 1, 31),
        const Recurrence(RecurrenceUnit.months),
        1,
        d(2028, 2, 29),
      ),
      (
        d(2026, 1, 30),
        const Recurrence(RecurrenceUnit.months),
        1,
        d(2026, 2, 28),
      ),
      (
        d(2028, 1, 30),
        const Recurrence(RecurrenceUnit.months),
        1,
        d(2028, 2, 29),
      ),
      (
        d(2026, 1, 29),
        const Recurrence(RecurrenceUnit.months),
        1,
        d(2026, 2, 28),
      ),
      (
        d(2028, 1, 29),
        const Recurrence(RecurrenceUnit.months),
        1,
        d(2028, 2, 29),
      ),
      (
        d(2026, 1, 29),
        const Recurrence(RecurrenceUnit.months),
        2,
        d(2026, 3, 29),
      ),
      (
        d(2026, 12, 31),
        const Recurrence(RecurrenceUnit.months),
        2,
        d(2027, 2, 28),
      ),
      (
        d(2026, 1, 31),
        const Recurrence(RecurrenceUnit.months, 2),
        1,
        d(2026, 3, 31),
      ),
      (
        d(2026, 1, 31),
        const Recurrence(RecurrenceUnit.months, 3),
        1,
        d(2026, 4, 30),
      ),
      (
        d(2028, 2, 29),
        const Recurrence(RecurrenceUnit.years),
        1,
        d(2029, 2, 28),
      ),
      (
        d(2028, 2, 29),
        const Recurrence(RecurrenceUnit.years),
        4,
        d(2032, 2, 29),
      ),
      (
        d(2026, 6, 15),
        const Recurrence(RecurrenceUnit.years),
        2,
        d(2028, 6, 15),
      ),
      (
        d(2026, 12, 28),
        const Recurrence(RecurrenceUnit.weeks),
        1,
        d(2027, 1, 4),
      ),
      (
        d(2026, 2, 20),
        const Recurrence(RecurrenceUnit.weeks, 2),
        1,
        d(2026, 3, 6),
      ),
      (
        d(2026, 2, 27),
        const Recurrence(RecurrenceUnit.days, 3),
        1,
        d(2026, 3, 2),
      ),
      (
        d(2028, 2, 27),
        const Recurrence(RecurrenceUnit.days),
        2,
        d(2028, 2, 29),
      ),
    ];
    for (final (start, rec, k, expected) in table) {
      test('$start ${rec.unit.name} x${rec.every} #$k is $expected', () {
        expect(rec.occurrence(start, k), expected);
      });
    }
  });

  group('occurrences in a window', () {
    test('monthly on the 31st lands on every month end through a year', () {
      final days = const Recurrence(RecurrenceUnit.months)
          .between(d(2026, 1, 31), d(2026, 1, 1), d(2026, 12, 31));
      expect(
        [for (final x in days) x.toString()],
        [
          '2026-01-31',
          '2026-02-28',
          '2026-03-31',
          '2026-04-30',
          '2026-05-31',
          '2026-06-30',
          '2026-07-31',
          '2026-08-31',
          '2026-09-30',
          '2026-10-31',
          '2026-11-30',
          '2026-12-31',
        ],
      );
    });

    test(
      'the window includes both ends and starts no earlier than the start',
      () {
        final rec = const Recurrence(RecurrenceUnit.weeks);
        expect(rec.between(d(2026, 12, 7), d(2026, 12, 1), d(2026, 12, 21)), [
          d(2026, 12, 7),
          d(2026, 12, 14),
          d(2026, 12, 21),
        ]);
        expect(
          rec.between(d(2026, 12, 7), d(2026, 12, 8), d(2026, 12, 13)),
          isEmpty,
        );
        expect(
          rec.between(d(2026, 12, 7), d(2026, 12, 22), d(2026, 12, 1)),
          isEmpty,
        );
      },
    );

    test('a window far after the start finds the right days', () {
      expect(
        const Recurrence(
          RecurrenceUnit.days,
          10,
        ).between(d(2020, 1, 1), d(2026, 12, 1), d(2026, 12, 31)),
        [
          for (final day in [d(2026, 12, 5), d(2026, 12, 15), d(2026, 12, 25)])
            day,
        ],
      );
    });

    test('the next one on or after a day', () {
      const rec = Recurrence(RecurrenceUnit.months);
      expect(rec.nextOnOrAfter(d(2026, 1, 31), d(2026, 2, 1)), d(2026, 2, 28));
      expect(rec.nextOnOrAfter(d(2026, 1, 31), d(2026, 2, 28)), d(2026, 2, 28));
      expect(rec.nextOnOrAfter(d(2026, 5, 10), d(2026, 1, 1)), d(2026, 5, 10));
    });
  });

  test('an interval below one is refused', () {
    expect(
      () => Recurrence(RecurrenceUnit.days, 0),
      throwsA(isA<AssertionError>()),
    );
  });

  group('the nearest occurrence to a day', () {
    const monthly = Recurrence(RecurrenceUnit.months);
    test('is the day itself when the day is one', () {
      expect(monthly.nearest(d(2026, 1, 15), d(2026, 11, 15)), d(2026, 11, 15));
    });
    test('is the closer of the one before and the one after', () {
      expect(monthly.nearest(d(2026, 1, 15), d(2026, 11, 1)), d(2026, 11, 15));
      expect(monthly.nearest(d(2026, 1, 1), d(2026, 12, 15)), d(2026, 12, 1));
    });
    test('can fall before the start', () {
      expect(
        monthly.nearest(d(2026, 12, 15), d(2026, 11, 20)),
        d(2026, 11, 15),
      );
    });
    test('takes the one before on a tie', () {
      const everyOther = Recurrence(RecurrenceUnit.days, 2);
      expect(
        everyOther.nearest(d(2026, 12, 1), d(2026, 12, 4)),
        d(2026, 12, 3),
      );
      expect(
        const Recurrence(
          RecurrenceUnit.days,
          4,
        ).nearest(d(2026, 12, 1), d(2026, 12, 3)),
        d(2026, 12, 1),
      );
    });
  });
}
