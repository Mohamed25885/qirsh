import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/recurrence.dart';
import 'package:qirsh/domain/recurring_edit.dart';
import 'package:qirsh/domain/recurring_rule.dart';

CalendarDay d(int y, int m, int day) => CalendarDay(y, m, day);

RecurringRule rule(
  CalendarDay start, [
  RecurrenceUnit unit = RecurrenceUnit.months,
]) => RecurringRule.draft(
  kind: EntryType.expense,
  name: 'Rent',
  accountId: 'a',
  amount: Money(100, 'EGP'),
  categoryId: 'c',
  recurrence: Recurrence(unit),
  start: start,
);

MadeOccurrence pending(String id, CalendarDay day, {bool deleted = false}) =>
    (id: id, day: day, pending: true, deleted: deleted);
MadeOccurrence confirmed(String id, CalendarDay day) =>
    (id: id, day: day, pending: false, deleted: false);

void main() {
  test('a Pending one this period moves to the new date in it', () {
    final plan = planRuleEdit(rule(d(2026, 10, 28)), d(2026, 12, 19), [
      confirmed('nov', d(2026, 11, 1)),
      pending('dec', d(2026, 12, 1)),
    ]);
    expect(plan, [(id: 'dec', to: d(2026, 12, 28))]);
  });

  test('a Pending one in an earlier period keeps its date', () {
    final plan = planRuleEdit(rule(d(2026, 10, 28)), d(2026, 12, 19), [
      pending('nov', d(2026, 11, 1)),
    ]);
    expect(plan, [(id: 'nov', to: d(2026, 11, 1))]);
  });

  test('one with no date in its period under the new start is discarded', () {
    final plan = planRuleEdit(rule(d(2027, 1, 1)), d(2026, 12, 19), [
      pending('dec', d(2026, 12, 1)),
    ]);
    expect(plan, [(id: 'dec', to: null)]);
  });

  test('a second one in a period is discarded', () {
    // Daily to weekly: Thursday 3 Dec was confirmed, Saturday 5 Dec waits.
    final plan = planRuleEdit(
      rule(d(2026, 12, 1), RecurrenceUnit.weeks),
      d(2026, 12, 5),
      [confirmed('thu', d(2026, 12, 3)), pending('sat', d(2026, 12, 5))],
    );
    expect(plan, [(id: 'sat', to: null)]);
  });

  test('a discarded one is left alone', () {
    final plan = planRuleEdit(rule(d(2026, 10, 28)), d(2026, 12, 19), [
      pending('dec', d(2026, 12, 1), deleted: true),
    ]);
    expect(plan, isEmpty);
  });

  test('a discarded Pending counts for its period', () {
    // Weekly to monthly: week 1's was discarded, weeks 2 to 4 wait.
    final plan = planRuleEdit(rule(d(2026, 12, 1)), d(2026, 12, 28), [
      pending('w1', d(2026, 12, 1), deleted: true),
      pending('w2', d(2026, 12, 8)),
      pending('w3', d(2026, 12, 15)),
      pending('w4', d(2026, 12, 22)),
    ]);
    expect(plan.where((c) => c.to != null), isEmpty);
    expect(plan, hasLength(3));
  });
}
