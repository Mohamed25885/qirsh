import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/first_weekday.dart';
import 'package:qirsh/domain/goal.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/rate.dart';

void main() {
  Money egp(int units) => Money(units * 100, 'EGP');
  CalendarDay day(String text) => CalendarDay.parse(text);
  final today = day('2026-12-22'); // A Tuesday.

  GoalProgress goal({
    GoalEvery every = GoalEvery.week,
    int amount = 500,
    String started = '2026-11-28',
    Map<String, int> moves = const {},
    int firstWeekday = DateTime.saturday,
    CalendarDay? on,
    String target = 'EGP',
    Rate? Function(CalendarDay day)? rateOn,
  }) => GoalProgress.every(
    goal: Goal(
      id: 'g',
      name: 'Rainy day',
      accountId: 'a',
      target: Money(amount * 100, target),
      every: every,
      started: day(started),
    ),
    balance: egp(moves.values.fold(0, (a, b) => a + b)),
    moves: [
      for (final MapEntry(:key, :value) in moves.entries)
        (day: day(key), amount: egp(value)),
    ],
    today: on ?? today,
    firstWeekday: firstWeekday,
    rateOn: rateOn ?? (_) => null,
  );

  List<(String, String, int?)> spans(GoalProgress g) => [
    for (final p in g.periods)
      ('${p.first}', '${p.last}', p.arrived?.minorUnits),
  ];

  test("a week starts on the region's first day", () {
    expect(firstWeekdayOf('EG'), DateTime.saturday);
    expect(firstWeekdayOf('sa'), DateTime.sunday);
    expect(firstWeekdayOf('US'), DateTime.sunday);
    expect(firstWeekdayOf('GB'), DateTime.monday);
    expect(firstWeekdayOf('MV'), DateTime.friday);
    expect(firstWeekdayOf(null), DateTime.monday);

    expect(today.firstOfWeek(DateTime.saturday), day('2026-12-19'));
    expect(today.firstOfWeek(DateTime.sunday), day('2026-12-20'));
    expect(today.firstOfWeek(DateTime.monday), day('2026-12-21'));
    expect(day('2026-12-19').firstOfWeek(DateTime.saturday), day('2026-12-19'));
    expect(day('2026-12-18').firstOfWeek(DateTime.saturday), day('2026-12-12'));
    // Over the end of a year.
    expect(day('2027-01-01').firstOfWeek(DateTime.saturday), day('2026-12-26'));
  });

  test('each week is checked on its own: a missed one is not carried over', () {
    final g = goal(
      moves: {
        '2026-11-28': 500,
        '2026-12-12': 200,
        '2026-12-18': 300,
        '2026-12-19': 300,
      },
    );
    expect(spans(g), [
      ('2026-12-19', '2026-12-25', 30000),
      ('2026-12-12', '2026-12-18', 50000),
      ('2026-12-05', '2026-12-11', 0),
      ('2026-11-28', '2026-12-04', 50000),
    ]);
    expect([for (final p in g.periods) p.isMet], [false, true, false, true]);
    expect(g.status, GoalStatus.behind);
    // 200, not 700 with the missed week.
    expect(g.short, egp(200));
    expect(g.shortKept, egp(200));
    expect(g.balance, egp(1300));
  });

  test('more than one week needs is not carried over either', () {
    final g = goal(started: '2026-12-12', moves: {'2026-12-14': 5000});
    expect(g.short, egp(500));
    expect(g.status, GoalStatus.behind);
  });

  test('a Transfer out counts in its own week', () {
    final g = goal(
      started: '2026-12-12',
      moves: {'2026-12-14': 500, '2026-12-19': 500, '2026-12-20': -600},
    );
    expect(spans(g).first.$3, -10000);
    // What was taken out has to come back too.
    expect(g.short, egp(600));
    expect(g.periods.last.isMet, isTrue);
  });

  test('months run from the 1st, over the year', () {
    final g = goal(
      every: GoalEvery.month,
      amount: 3000,
      started: '2026-11-20',
      on: day('2027-01-31'),
      moves: {'2026-11-30': 3000, '2027-01-01': 3000},
    );
    expect(spans(g), [
      ('2027-01-01', '2027-01-31', 300000),
      ('2026-12-01', '2026-12-31', 0),
      ('2026-11-01', '2026-11-30', 300000),
    ]);
    expect(g.status, GoalStatus.onTrack);
    expect(g.short, egp(0));
    expect(g.shortKept, isNull);
  });

  test('money dated before the Goal was made shows its week too', () {
    final g = goal(started: '2026-12-20', moves: {'2026-12-08': 500});
    expect(g.periods, hasLength(3));
    // Only the last 12 are kept, however long ago it began.
    expect(goal(started: '2020-01-01').periods, hasLength(12));
    // A clock set back can't leave a Goal without this week.
    expect(goal(started: '2027-05-01').periods, hasLength(1));
  });

  test('kept in another currency, each week uses the rate it ended with', () {
    final g = goal(
      amount: 10,
      target: 'USD',
      started: '2026-12-12',
      moves: {'2026-12-14': 500, '2026-12-19': 500},
      rateOn: (on) => Rate.tryParse(on == today ? '0.025' : '0.02'),
    );
    expect(g.converted, isTrue);
    expect(g.periods.first.arrived, Money(1300, 'USD'));
    expect(g.periods.last.arrived, Money(1000, 'USD'));
    expect(g.saved, Money(2500, 'USD'));

    final unknown = goal(amount: 10, target: 'USD', moves: {'2026-12-19': 500});
    expect(unknown.status, isNull);
    expect(unknown.short, isNull);
    expect(unknown.shortKept, isNull);
  });

  test('a Transfer about to be saved counts in the week it is dated', () {
    final g = goal(started: '2026-12-12', moves: {'2026-12-19': 300});
    final now = g.after(egp(200), today);
    expect(now.status, GoalStatus.onTrack);
    expect(now.balance, egp(500));
    final before = g.after(egp(500), day('2026-12-15'));
    expect(before.short, egp(200));
    expect(before.periods.last.isMet, isTrue);
  });
}
