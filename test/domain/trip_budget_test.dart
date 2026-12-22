import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/coverage.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/trip.dart';
import 'package:qirsh/domain/trip_budget.dart';

Money usd(num dollars) => Money((dollars * 100).round(), 'USD');
CalendarDay dec(int day) => CalendarDay(2026, 12, day);

/// The Daily Pool, the Daily Budget, over or under so far, and Catch-up (#13).
void main() {
  Trip trip({int days = 25, num budget = 1500}) => Trip(
    id: 't',
    name: 'Vietnam',
    start: dec(1),
    end: dec(1).plusDays(days - 1),
    budget: usd(budget),
  );

  TripSpend spend(
    num amount,
    int day, {
    TripPart part = TripPart.daily,
    Coverage? coverage,
  }) => TripSpend(
    entryId: '$part$day$amount',
    part: part,
    amount: usd(amount),
    day: dec(1).plusDays(day - 1),
    coverage: coverage,
  );

  TripBudget on(int day, List<TripSpend> spends, {Trip? of}) => TripBudget(
    of ?? trip(),
    TripTotals('USD', spends),
    dec(1).plusDays(day - 1),
  );

  final before = [
    spend(400, -20, part: TripPart.preTrip),
    spend(75, 2, part: TripPart.oneOff),
  ];

  test('the Daily Budget leaves out Pre-trip Expenses and One-offs', () {
    final b = on(4, [...before, spend(23.40, 4)]);
    expect(b.pool, usd(1025));
    expect(b.setAside, usd(475));
    expect(b.dailyBudget, usd(41));
    expect(b.dayNumber, 4);
    expect(b.spentToday, usd(23.40));
    expect(b.leftToday, usd(17.60));
  });

  test('it is fixed: spending does not move it', () {
    expect(on(4, [...before, spend(900, 1)]).dailyBudget, usd(41));
  });

  test('under so far is saved, over so far is over', () {
    // 4 days at USD 41 is USD 164.
    expect(on(4, [...before, spend(146, 1)]).saved, usd(18));
    expect(on(4, [...before, spend(146, 1)]).over, usd(0));
    expect(on(4, [...before, spend(200, 1)]).over, usd(36));
    expect(on(4, [...before, spend(200, 1)]).saved, usd(0));
  });

  test('what does not divide evenly is not lost by the last day', () {
    final b = on(3, [], of: trip(days: 3, budget: 100));
    expect(b.dailyBudget, usd(33.33));
    expect(b.saved, usd(100));
  });

  test('a multi-day Expense counts a share on each day it covers', () {
    final hostel = spend(
      40,
      2,
      coverage: Coverage(dec(2), dec(6), CoverageUnit.nights),
    );
    final b = on(3, [...before, hostel]);
    expect(b.spentOn, [
      usd(0),
      for (var i = 0; i < 4; i++) usd(10),
      for (var i = 0; i < 20; i++) usd(0),
    ]);
    expect(b.spentToday, usd(10));
    expect(b.spentToDate, usd(20));
    expect(b.saved, usd(123 - 20));
    // It is paid, so it is all out of the pool.
    expect(b.poolLeft, usd(985));
    expect(b.dailyAverage, usd(6.66));
  });

  test('shares outside the Trip count on its first or last day', () {
    final early = spend(
      30,
      1,
      coverage: Coverage(dec(1).plusDays(-2), dec(1), CoverageUnit.days),
    );
    final late = spend(
      20,
      25,
      coverage: Coverage(dec(25), dec(27), CoverageUnit.nights),
    );
    final b = on(25, [early, late]);
    expect(b.spentOn.first, usd(30));
    expect(b.spentOn.last, usd(20));
  });

  test('a Refund takes away, over the days its Coverage had', () {
    final nights = Coverage(dec(2), dec(6), CoverageUnit.nights);
    final b = on(3, [
      spend(40, 2, coverage: nights),
      spend(-40, 3, coverage: nights),
    ]);
    expect(b.spentToDate, usd(0));
    expect(b.spentOn.every((m) => m.minorUnits == 0), isTrue);
  });

  test('a Refund above today\'s spending leaves no more than the whole '
      'Daily Budget', () {
    final b = on(4, [...before, spend(-10, 4)]);
    expect(b.leftToday, usd(41));
    expect(b.spentToday, usd(-10));
  });

  group('Catch-up', () {
    // USD 36 over on day 4 of 25, at USD 41 a day.
    final b = on(4, [...before, spend(200, 1)]);

    test('spreads what is over across the days left', () {
      expect(b.daysAfterToday, 21);
      // 41 - 36 / 21 = 39.28
      expect(b.catchUp(21), usd(39.28));
    });

    test('or across the days picked', () {
      expect(b.catchUp(4), usd(32));
      expect(b.catchUp(1), usd(5));
    });

    test('says so when the days are too few', () {
      final far = on(4, [...before, spend(364, 1)]);
      expect(far.over, usd(200));
      expect(far.catchUp(4), isNull);
      expect(far.catchUp(5), usd(1));
      expect(far.minCatchUpDays, 5);
    });

    test('never past the end, nor on the last day', () {
      expect(b.catchUp(22), isNull);
      expect(on(25, [...before, spend(1100, 1)]).daysAfterToday, 0);
      expect(on(25, [...before, spend(1100, 1)]).minCatchUpDays, isNull);
    });

    test('is not offered under budget', () {
      expect(on(4, [...before, spend(10, 1)]).catchUp(4), isNull);
    });

    test('never suggests zero', () {
      // USD 204.99 over leaves one cent for five days.
      final b = on(4, [...before, spend(368.99, 1)]);
      expect(b.over, usd(204.99));
      expect(b.catchUp(5), isNull);
      expect(b.catchUp(6), usd(6.83));
    });

    test('rounds down, so following it always gets back on track', () {
      for (final n in [1, 2, 3, 7, 11, 21]) {
        final daily = b.catchUp(n)!;
        expect(
          b.over.minorUnits + daily.minorUnits * n,
          lessThanOrEqualTo(b.dailyBudget.minorUnits * n),
        );
      }
    });
  });

  test('with the pool used up before the Trip, it is over from the start', () {
    final flights = spend(1600, -5, part: TripPart.preTrip);
    expect(on(1, [flights]).over, usd(100));
    final b = on(2, [flights, spend(20, 1)]);
    expect(b.pool, usd(-100));
    expect(b.dailyBudget, usd(0));
    expect(b.over, usd(120));
    expect(b.minCatchUpDays, isNull);
  });

  test('before and after the Trip, the day is its first or last', () {
    expect(on(-3, const []).dayNumber, 1);
    expect(on(40, const []).dayNumber, 25);
  });

  group('a Trip ended early', () {
    final early = Trip(
      id: 't',
      name: 'Vietnam',
      start: dec(1),
      end: dec(25),
      budget: usd(1500),
      endedOn: dec(24),
    );

    test('keeps its Daily Budget, over the days travelled', () {
      final b = TripBudget(
        early,
        TripTotals('USD', [...before, spend(937, 1)]),
        dec(31),
      );
      expect(b.dailyBudget, usd(41));
      expect(b.spentOn, hasLength(24));
      expect(b.dayNumber, 24);
      expect(b.dailyAverage, usd(39.04));
    });

    test('takes no more Entries from that day on', () {
      expect(early.covers(dec(23)), isTrue);
      expect(early.covers(dec(24)), isFalse);
      expect(early.isPast(dec(24)), isTrue);
      final next = Trip(
        id: 'n',
        name: 'Laos',
        start: dec(24),
        end: dec(30),
        budget: usd(100),
      );
      expect(early.overlaps(next), isFalse);
      expect(next.overlaps(early), isFalse);
    });
  });

  test('ended after its last day, a Trip is all its days', () {
    final late = Trip(
      id: 't',
      name: 'Vietnam',
      start: dec(1),
      end: dec(10),
      budget: usd(100),
      endedOn: dec(14),
    );
    expect(late.start.daysUntil(late.lastDay!) + 1, 10);
    expect(late.covers(dec(10)), isTrue);
  });

  group('a Daily Budget the user typed (#130)', () {
    Trip typed({num? total, int? days = 25}) => Trip(
      id: 't',
      name: 'Vietnam',
      start: dec(1),
      end: days == null ? null : dec(1).plusDays(days - 1),
      budget: total == null ? null : usd(total),
      dailyBudget: usd(40),
    );

    test('takes the place of the one worked out, and moves for nothing', () {
      final b = on(4, [...before, spend(100, 1)], of: typed(total: 1500));
      expect(b.dailyBudget, usd(40));
      expect(b.pool, usd(1025));
      // 4 days at USD 40, less USD 100. One-offs and Pre-trip don't count.
      expect(b.saved, usd(60));
      expect(b.poolLeft, usd(925));
    });

    test('is still kept to when the Trip Budget is used up', () {
      final b = on(4, before, of: typed(total: 300));
      expect(b.pool, usd(-175));
      expect(b.saved, usd(160));
      expect(b.over, usd(0));
    });

    test('needs no Trip Budget, so there is no pool', () {
      final b = on(4, [...before, spend(200, 1)], of: typed());
      expect(b.pool, isNull);
      expect(b.poolLeft, isNull);
      expect(b.over, usd(40));
      // 21 days left: USD 40 - 40 / 21, rounded down.
      expect(b.catchUp(21), usd(38.09));
    });

    test('with no last day the Trip goes on, a Catch-up over 14 days at '
        'most', () {
      final b = on(90, [spend(3800, 2)], of: typed(days: null));
      expect(b.dayNumber, 90);
      expect(b.spentOn, hasLength(90));
      expect(b.over, usd(200));
      expect(b.daysAfterToday, 14);
      expect(b.catchUp(14), usd(25.71));
      expect(b.catchUp(3), isNull);
      expect(b.minCatchUpDays, 6);
      expect(b.catchUp(15), isNull);
    });

    test('with no last day, nights still to come are not counted today', () {
      final b = on(2, [
        spend(
          100,
          1,
          coverage: Coverage(dec(1), dec(6), CoverageUnit.nights),
        ),
      ], of: typed(days: null));
      expect(b.spentToday, usd(20));
      expect(b.spentToDate, usd(40));
      expect(b.spentOn, hasLength(5));
      expect(b.dayNumber, 2);
    });
  });

  test('a Trip needs a Trip Budget or a Daily Budget, the latter with no last '
      'day, in one currency', () {
    Trip make({CalendarDay? end, Money? budget, Money? daily}) => Trip(
      id: 't',
      name: 'T',
      start: dec(1),
      end: end,
      budget: budget,
      dailyBudget: daily,
    );
    expect(() => make(end: dec(5)), throwsArgumentError);
    expect(() => make(budget: usd(100)), throwsArgumentError);
    expect(
      () => make(daily: usd(1), budget: Money(1, 'EGP')),
      throwsArgumentError,
    );
    expect(make(daily: usd(1)).currency, 'USD');
  });

  test('a Trip with no last day takes up every day until it is ended', () {
    Trip open([CalendarDay? ended]) => Trip(
      id: 'o',
      name: 'Open',
      start: dec(10),
      dailyBudget: usd(40),
      endedOn: ended,
    );
    Trip fixed(int from, int to) => Trip(
      id: 'f',
      name: 'Fixed',
      start: dec(from),
      end: dec(to),
      budget: usd(1),
    );
    expect(open().covers(dec(10).plusDays(4000)), isTrue);
    expect(open().covers(dec(9)), isFalse);
    expect(open().isPast(dec(10).plusDays(4000)), isFalse);
    expect(open().overlaps(fixed(20, 25)), isTrue);
    expect(fixed(20, 25).overlaps(open()), isTrue);
    expect(fixed(1, 9).overlaps(open()), isFalse);
    expect(open().lastDay, isNull);
    final ended = open(dec(15));
    expect(ended.isPast(dec(15)), isTrue);
    expect(ended.lastDay, dec(15));
    expect(ended.covers(dec(14)), isTrue);
    expect(ended.covers(dec(15)), isFalse);
    expect(ended.overlaps(fixed(15, 20)), isFalse);
  });
}
