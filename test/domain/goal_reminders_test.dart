import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/goal.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/rate.dart';
import 'package:qirsh/domain/recurrence.dart';
import 'package:qirsh/domain/entry.dart';
import 'package:qirsh/domain/recurring_rule.dart';
import 'package:qirsh/domain/reminders.dart';

Money egp(int units) => Money(units * 100, 'EGP');

/// Vietnam: EGP 14,000 of 20,000 by 22 March, 2,000 of it this month.
GoalProgress dated({
  String id = 'g',
  int saved = 14000,
  int month = 2000,
  CalendarDay? date,
  bool notes = true,
  required DateTime now,
}) => GoalProgress(
  goal: Goal(
    id: id,
    name: 'Vietnam',
    accountId: 'a',
    target: egp(20000),
    date: date ?? CalendarDay(2027, 3, 22),
    notes: notes,
  ),
  balance: egp(saved),
  start: egp(saved - month),
  arrived: egp(month),
  today: CalendarDay.of(now),
);

GoalProgress every(
  GoalEvery every, {
  required DateTime now,
  List<GoalMove> moves = const [],
}) => GoalProgress.every(
  goal: Goal(
    id: 'w',
    name: 'Rainy day',
    accountId: 'a',
    target: egp(500),
    every: every,
    started: CalendarDay(2026, 12, 1),
  ),
  balance: egp(0),
  moves: moves,
  today: CalendarDay.of(now),
  firstWeekday: DateTime.saturday,
  rateOn: (_) => null,
);

List<Reminder> plan(DateTime now, List<GoalProgress> goals) => planReminders(
  now: now,
  rules: const [],
  cards: const [],
  pendingCount: 0,
  goals: goals,
);

void main() {
  final tuesday = DateTime(2026, 12, 22, 8);

  test(
    'a Goal by a date never gets two notes within a week, always by day',
    () {
      // Replan every 5 hours for 10 weeks, and collect what would really fire.
      for (final id in ['g', 'h', 'another', '3f2a']) {
        final fired = <DateTime>{};
        var now = tuesday;
        final end = DateTime(2027, 3, 2);
        while (now.isBefore(end)) {
          final next = now.add(const Duration(hours: 5));
          for (final r in plan(now, [dated(id: id, now: now)])) {
            if (!r.at.isAfter(next)) fired.add(r.at);
          }
          now = next;
        }
        final times = fired.toList()..sort();
        expect(times.length, inInclusiveRange(9, 11));
        for (var i = 1; i < times.length; i++) {
          final days = CalendarDay.of(times[i - 1])
              .daysUntil(CalendarDay.of(times[i]));
          expect(days, greaterThanOrEqualTo(7));
        }
        for (final t in times) {
          expect(t.hour, inInclusiveRange(9, 18));
        }
      }
    },
  );

  test('every line is true when it is picked', () {
    Set<GoalLineKind> kinds(int saved, int month) {
      final found = <GoalLineKind>{};
      for (var week = 0; week < 12; week++) {
        final now = DateTime(2026, 12, 22 + 7 * week, 8);
        final goal = dated(saved: saved, month: month, now: now);
        found.addAll(plan(now, [goal]).map((r) => r.goal!.kind));
      }
      return found;
    }

    expect(kinds(14000, 2000), {
      GoalLineKind.saved,
      GoalLineKind.percent,
      GoalLineKind.left,
      GoalLineKind.halfway,
      GoalLineKind.month,
    });
    expect(kinds(10000, 0), {
      GoalLineKind.saved,
      GoalLineKind.percent,
      GoalLineKind.left,
    });
    // Nothing to be glad about yet, or nothing left to do.
    expect(kinds(0, 0), isEmpty);
    expect(kinds(20000, 0), isEmpty);
    // "This month" is only said in this month.
    for (var i = 0; i < 40; i++) {
      for (final r in plan(tuesday, [dated(id: 'g$i', now: tuesday)])) {
        if (r.goal!.kind == GoalLineKind.month) {
          expect(r.at.month, 12);
          expect(r.goal!.amount, egp(2000));
        }
        if (r.goal!.kind == GoalLineKind.percent) expect(r.goal!.percent, 70);
      }
    }
  });

  test('notes stop at the date, and a converted amount says so', () {
    final date = CalendarDay(2026, 12, 25);
    for (final id in ['a', 'b', 'c', 'd', 'e', 'f', 'g']) {
      for (final r in plan(tuesday, [
        dated(id: id, date: date, now: tuesday),
      ])) {
        expect(CalendarDay.of(r.at) > date, isFalse);
      }
    }
    final usd = GoalProgress(
      goal: Goal(
        id: 'u',
        name: 'Japan',
        accountId: 'a',
        target: Money(150000, 'USD'),
        date: CalendarDay(2027, 8, 31),
      ),
      balance: egp(24650),
      start: egp(24650),
      arrived: egp(0),
      today: CalendarDay.of(tuesday),
      startRate: Rate.tryParse('0.02'),
      rate: Rate.tryParse('0.02'),
    );
    expect(plan(tuesday, [usd]), hasLength(3));
    expect(plan(tuesday, [usd]).map((r) => r.goal!.about), everyElement(true));
  });

  test('a Weekly or Monthly Goal is reminded as each period starts', () {
    String when(Reminder r) => '${CalendarDay.of(r.at)} ${r.at.hour}';
    final weekly = plan(tuesday, [every(GoalEvery.week, now: tuesday)]);
    expect(weekly.map(when), ['2026-12-26 9', '2027-01-02 9', '2027-01-09 9']);
    expect(weekly.first.goal!.kind, GoalLineKind.put);
    expect(weekly.first.goal!.amount, egp(500));
    expect(plan(tuesday, [every(GoalEvery.month, now: tuesday)]).map(when), [
      '2027-01-01 9',
      '2027-02-01 9',
      '2027-03-01 9',
    ]);
    // Early on its first morning, this week's own still comes.
    final saturday = DateTime(2026, 12, 26, 7);
    expect(
      when(plan(saturday, [every(GoalEvery.week, now: saturday)]).first),
      '2026-12-26 9',
    );
  });

  test('a week whose amount is in already is not asked for', () {
    final saturday = DateTime(2026, 12, 26, 7);
    final paid = every(
      GoalEvery.week,
      now: saturday,
      moves: [(day: CalendarDay(2026, 12, 26), amount: egp(500))],
    );
    expect(plan(saturday, [paid]).first.at, DateTime(2027, 1, 2, 9));
  });

  test('switched off it says nothing, and bills go before Goals', () {
    expect(plan(tuesday, [dated(notes: false, now: tuesday)]), isEmpty);
    final many = planReminders(
      now: tuesday,
      rules: [
        for (var i = 0; i < 13; i++)
          RecurringRule(
            id: 'r$i',
            kind: EntryType.expense,
            name: 'Rent',
            accountId: 'a',
            amount: egp(1),
            categoryId: 'c',
            recurrence: const Recurrence(RecurrenceUnit.months),
            start: CalendarDay(2026, 12, 30),
            remindDaysBefore: 0,
          ),
      ],
      cards: const [],
      pendingCount: 0,
      goals: [
        dated(now: tuesday),
        dated(id: 'h', now: tuesday),
      ],
    );
    expect(many, hasLength(maxReminders));
    expect(many.where((r) => r.kind == ReminderKind.rule), hasLength(39));
    final times = many.map((r) => r.at).toList();
    expect(times, [...times]..sort());
  });
}
