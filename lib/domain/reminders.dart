import 'calendar_day.dart';
import 'money.dart';
import 'recurring_rule.dart';

/// What a Reminder is about (ADR 0024).
enum ReminderKind { rule, cardDue, pending }

/// One local notification to be shown at [at], planned by [planReminders].
/// It says what it is about, not the words: the scheduler writes those in the
/// user's language, so this stays plain Dart.
final class Reminder {
  const Reminder({
    required this.id,
    required this.at,
    required this.kind,
    this.subject = '',
    this.daysBefore = 0,
    this.day,
  });

  /// Fixed for the same thing at the same time, so planning again gives the
  /// same ids.
  final int id;
  final DateTime at;
  final ReminderKind kind;

  /// The rule's name or the Credit Card's name.
  final String subject;

  /// How many days before [day] this fires; 0 is the day itself.
  final int daysBefore;

  /// The Occurrence or Due Day it is about.
  final CalendarDay? day;

  @override
  bool operator ==(Object other) =>
      other is Reminder &&
      other.id == id &&
      other.at == at &&
      other.kind == kind &&
      other.subject == subject &&
      other.daysBefore == daysBefore &&
      other.day == day;

  @override
  int get hashCode => Object.hash(id, at, kind, subject, daysBefore, day);
}

/// A Credit Card with something owed on it, for its Due Day Reminder.
final class CardDue {
  const CardDue({
    required this.id,
    required this.name,
    required this.dueDay,
    required this.owed,
  });

  final String id;
  final String name;

  /// 1 to 31; a short month's last day stands in for a day it doesn't have.
  final int dueDay;

  /// What is owed, above zero.
  final Money owed;
}

/// The only way Qirsh asks the phone to show Reminders (ADR 0024). Tests use
/// a fake one.
abstract interface class ReminderScheduler {
  /// Asks the user to allow notifications, if the phone asks at all. False
  /// when they said no or the phone won't show them.
  Future<bool> requestPermission();

  /// Makes exactly [reminders] the ones that are scheduled: whatever was
  /// scheduled before and isn't in the list is cancelled.
  Future<void> replaceAll(List<Reminder> reminders);
}

/// The hour of the morning Reminders fire.
const reminderHour = 9;

/// How many Occurrences ahead of a rule are planned.
const _occurrencesAhead = 3;

/// How many days before the Due Day the first card Reminder fires.
const cardDueDaysBefore = 3;

/// Phones cap what can be scheduled (iOS keeps 64), so the plan stays small.
// shortcut: 40 soonest Reminders; a user with more rules than that loses the
// far ones until they are within reach, which opening the app re-plans.
const maxReminders = 40;

/// Every Reminder that should be scheduled from [now] on (ADR 0024):
/// - for each rule with a reminder setting, its next few Occurrences, N days
///   before at 9;
/// - for each Credit Card in [cards] (only those that owe something), 3 days
///   before its next Due Day and on it;
/// - when [pendingCount] is above zero, one Reminder at the next 9.
///
/// A moment already past is left out. Run it again whenever a rule, a
/// balance or the Inbox changes: a card paid off disappears from the plan, so
/// its Reminder is cancelled.
List<Reminder> planReminders({
  required DateTime now,
  required List<RecurringRule> rules,
  required List<CardDue> cards,
  required int pendingCount,
}) {
  final today = CalendarDay.of(now);
  final plan = <Reminder>[];

  DateTime morning(CalendarDay day) => now.isUtc
      ? DateTime.utc(day.year, day.month, day.day, reminderHour)
      : DateTime(day.year, day.month, day.day, reminderHour);

  void add(
    ReminderKind kind,
    String key,
    CalendarDay day, {
    String subject = '',
    int daysBefore = 0,
    CalendarDay? about,
  }) {
    final at = morning(day);
    if (!at.isAfter(now)) return;
    plan.add(
      Reminder(
        id: _id('$kind/$key/$day'),
        at: at,
        kind: kind,
        subject: subject,
        daysBefore: daysBefore,
        day: about,
      ),
    );
  }

  for (final rule in rules) {
    final before = rule.remindDaysBefore;
    if (before == null) continue;
    var next = today;
    for (var i = 0; i < _occurrencesAhead; i++) {
      final occurrence = rule.nextOnOrAfter(next);
      add(
        ReminderKind.rule,
        rule.id,
        occurrence.plusDays(-before),
        subject: rule.name,
        daysBefore: before,
        about: occurrence,
      );
      next = occurrence.plusDays(1);
    }
  }
  for (final card in cards) {
    if (card.owed.minorUnits <= 0) continue;
    final due = today.nextDayOfMonth(card.dueDay);
    for (final before in [cardDueDaysBefore, 0]) {
      add(
        ReminderKind.cardDue,
        card.id,
        due.plusDays(-before),
        subject: card.name,
        daysBefore: before,
        about: due,
      );
    }
  }
  if (pendingCount > 0) {
    final soon = morning(today).isAfter(now) ? today : today.plusDays(1);
    add(ReminderKind.pending, 'inbox', soon);
  }
  plan.sort((a, b) => a.at.compareTo(b.at));
  return plan.length > maxReminders ? plan.sublist(0, maxReminders) : plan;
}

/// A fixed 31-bit number for [key] (FNV-1a), since notifications are
/// identified by an int.
int _id(String key) {
  var hash = 0x811c9dc5;
  for (final unit in key.codeUnits) {
    hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
  }
  return hash & 0x7fffffff;
}
