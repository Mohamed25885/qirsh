import 'calendar_day.dart';
import 'entry.dart';
import 'money.dart';
import 'recurrence.dart';

/// A Recurring Rule as the screens and reminders need it (ADR 0023).
final class RecurringRule {
  const RecurringRule({
    required this.id,
    required this.kind,
    required this.name,
    required this.accountId,
    required this.amount,
    required this.recurrence,
    required this.start,
    this.categoryId,
    this.estimated = false,
    this.remindDaysBefore,
  });

  /// A rule not saved yet: it has no id until `RecurringRepository.add` gives
  /// it one. Reminds a day before unless told otherwise.
  const RecurringRule.draft({
    required this.kind,
    required this.name,
    required this.accountId,
    required this.amount,
    required this.recurrence,
    required this.start,
    this.categoryId,
    this.estimated = false,
    this.remindDaysBefore = 1,
  }) : id = '';

  final String id;

  /// [EntryType.expense] or [EntryType.income] (salary).
  final EntryType kind;
  final String name;
  final String accountId;

  /// What each occurrence is, or the estimate of it.
  final Money amount;
  final String? categoryId;
  final Recurrence recurrence;
  final CalendarDay start;
  final bool estimated;

  /// Days before an occurrence to remind, or null for no reminder.
  final int? remindDaysBefore;

  /// The first occurrence on or after [day].
  CalendarDay nextOnOrAfter(CalendarDay day) =>
      recurrence.nextOnOrAfter(start, day);
}
