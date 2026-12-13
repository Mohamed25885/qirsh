import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/recurrence.dart';
import 'package:qirsh/domain/recurring_rule.dart';
import 'package:qirsh/domain/reminders.dart';

CalendarDay d(int y, int m, int day) => CalendarDay(y, m, day);

RecurringRule rule(
  CalendarDay start, {
  int? remind = 2,
  Recurrence every = const Recurrence(RecurrenceUnit.months),
  String id = 'r1',
}) => RecurringRule(
  id: id,
  kind: EntryType.expense,
  name: 'Rent',
  accountId: 'a',
  amount: Money(100, 'EGP'),
  categoryId: 'c',
  recurrence: every,
  start: start,
  remindDaysBefore: remind,
);

CardDue card(int dueDay, {int owed = 5000, String id = 'card'}) =>
    CardDue(id: id, name: 'Visa', dueDay: dueDay, owed: Money(owed, 'EGP'));

// Fake clock values are local times, as DateTime.now() gives.
DateTime at(int y, int m, int day, [int h = 0, int min = 0]) =>
    DateTime(y, m, day, h, min);

String when(Reminder r) =>
    '${r.at.year}-${r.at.month.toString().padLeft(2, '0')}-'
    '${r.at.day.toString().padLeft(2, '0')} ${r.at.hour}h';

void main() {
  test('a rule reminds N days before each of its next occurrences', () {
    final plan = planReminders(
      now: at(2026, 12, 12, 8),
      rules: [rule(d(2026, 10, 25))],
      cards: const [],
      pendingCount: 0,
    );
    expect(plan.map((r) => r.kind), everyElement(ReminderKind.rule));
    expect(plan.map(when), ['2026-12-23 9h', '2027-01-23 9h', '2027-02-23 9h']);
    expect(plan.first.subject, 'Rent');
    expect(plan.first.daysBefore, 2);
    expect(plan.first.day, d(2026, 12, 25));
  });

  test('a reminder whose moment has passed is skipped, the next stays', () {
    final plan = planReminders(
      now: at(2026, 12, 24, 10),
      rules: [rule(d(2026, 10, 25))],
      cards: const [],
      pendingCount: 0,
    );
    expect(plan.map(when).first, '2027-01-23 9h');
  });

  test('a rule with no reminder, or none due, plans nothing', () {
    expect(
      planReminders(
        now: at(2026, 12, 12),
        rules: [rule(d(2026, 10, 25), remind: null)],
        cards: const [],
        pendingCount: 0,
      ),
      isEmpty,
    );
  });

  test('a reminder on the day itself is at 9 that morning', () {
    final plan = planReminders(
      now: at(2026, 12, 12, 8),
      rules: [rule(d(2026, 12, 12), remind: 0)],
      cards: const [],
      pendingCount: 0,
    );
    expect(plan.map(when).first, '2026-12-12 9h');
  });

  test('a card that owes reminds 3 days before the Due Day and on it', () {
    final plan = planReminders(
      now: at(2026, 12, 12),
      rules: const [],
      cards: [card(20)],
      pendingCount: 0,
    );
    expect(plan.map((r) => r.kind), everyElement(ReminderKind.cardDue));
    expect(plan.map(when), ['2026-12-17 9h', '2026-12-20 9h']);
    expect(plan.first.subject, 'Visa');
    expect(plan.map((r) => r.daysBefore), [3, 0]);
  });

  test('a Due Day past this month is next month, clamped to a short one', () {
    final plan = planReminders(
      now: at(2027, 1, 31, 10),
      rules: const [],
      cards: [card(30)],
      pendingCount: 0,
    );
    // 30 January is gone; the 30th of February is the 28th.
    expect(plan.map(when), ['2027-02-25 9h', '2027-02-28 9h']);
  });

  test('a card that owes nothing has no reminder', () {
    expect(
      planReminders(
        now: at(2026, 12, 12),
        rules: const [],
        cards: [card(20, owed: 0)],
        pendingCount: 0,
      ),
      isEmpty,
    );
  });

  test('Pending Entries get one reminder, the next 9 in the morning', () {
    List<Reminder> plan(DateTime now, int n) => planReminders(
      now: now,
      rules: const [],
      cards: const [],
      pendingCount: n,
    );
    expect(plan(at(2026, 12, 12, 8), 2).map(when), ['2026-12-12 9h']);
    expect(plan(at(2026, 12, 12, 9, 30), 2).map(when), ['2026-12-13 9h']);
    expect(plan(at(2026, 12, 12, 8), 0), isEmpty);
    expect(plan(at(2026, 12, 12, 8), 1).single.kind, ReminderKind.pending);
  });

  test('ids are stable, differ, and fit in 31 bits', () {
    final input = (
      now: at(2026, 12, 12),
      rules: [
        rule(d(2026, 10, 25)),
        rule(d(2026, 10, 3), id: 'r2'),
      ],
      cards: [card(20)],
    );
    List<Reminder> plan() => planReminders(
      now: input.now,
      rules: input.rules,
      cards: input.cards,
      pendingCount: 1,
    );
    final ids = plan().map((r) => r.id).toList();
    expect(ids, plan().map((r) => r.id).toList());
    expect(ids.toSet(), hasLength(ids.length));
    expect(ids, everyElement(inInclusiveRange(0, 0x7fffffff)));
  });

  test('the plan is at most 40 reminders, soonest first', () {
    final plan = planReminders(
      now: at(2026, 12, 12),
      rules: [
        for (var i = 0; i < 30; i++)
          rule(
            d(2026, 12, 20),
            id: 'r$i',
            every: const Recurrence(RecurrenceUnit.weeks),
          ),
      ],
      cards: const [],
      pendingCount: 0,
    );
    expect(plan, hasLength(40));
    expect(plan.map((r) => r.at).toList(), [...plan.map((r) => r.at)]..sort());
  });
}
