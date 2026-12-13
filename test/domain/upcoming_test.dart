import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/recurrence.dart';
import 'package:qirsh/domain/recurring_rule.dart';
import 'package:qirsh/domain/reminders.dart';
import 'package:qirsh/domain/upcoming.dart';

CalendarDay d(int y, int m, int day) => CalendarDay(y, m, day);

RecurringRule rule(String name, CalendarDay start, [Recurrence? every]) =>
    RecurringRule(
      id: name,
      kind: EntryType.expense,
      name: name,
      accountId: 'a',
      amount: Money(100, 'EGP'),
      categoryId: 'c',
      recurrence: every ?? const Recurrence(RecurrenceUnit.months),
      start: start,
    );

void main() {
  final today = d(2026, 12, 12);

  test('the next Occurrences and the card Due Day, soonest first', () {
    final items = upcoming(
      today: today,
      rules: [rule('Rent', d(2026, 1, 25)), rule('Gym', d(2026, 1, 14))],
      cards: [
        CardDue(id: 'c', name: 'Visa', dueDay: 20, owed: Money(900, 'EGP')),
      ],
    );
    expect(items.map((i) => i.day.toString()), [
      '2026-12-14',
      '2026-12-20',
      '2026-12-25',
    ]);
    expect(items.map((i) => i.rule?.name ?? i.card?.name), [
      'Gym',
      'Visa',
      'Rent',
    ]);
  });

  test(
    'today counts, and what is beyond 30 days or over the limit is left out',
    () {
      expect(
        upcoming(
          today: today,
          rules: [
            rule('Today', d(2026, 12, 12)),
            rule(
              'Far',
              d(2026, 12, 12),
              const Recurrence(RecurrenceUnit.years),
            ),
          ],
          cards: const [],
        ).map((i) => i.rule!.name),
        // Both fall today, so the name breaks the tie.
        ['Far', 'Today'],
      );
      expect(
        upcoming(
          today: today,
          rules: [
            rule(
              'Yearly',
              d(2026, 6, 1),
              const Recurrence(RecurrenceUnit.years),
            ),
          ],
          cards: const [],
        ),
        isEmpty,
      );
      expect(
        upcoming(
          today: today,
          rules: [for (var i = 0; i < 9; i++) rule('r$i', d(2026, 12, 13 + i))],
          cards: const [],
          limit: 5,
        ),
        hasLength(5),
      );
    },
  );
}
