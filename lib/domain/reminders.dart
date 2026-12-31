import 'calendar_day.dart';
import 'goal.dart';
import 'money.dart';
import 'recurring_rule.dart';

/// What a Reminder is about (ADR 0024).
enum ReminderKind { rule, cardDue, inbox, goal }

/// A time of day at which the Inbox is reminded about (ADR 0067).
typedef InboxTime = ({int hour, int minute});

/// What a Goal's notification says (ADR 0054). The first five are for a Goal by
/// a date, and each is only picked when it is true; [put] opens a new week or
/// month.
enum GoalLineKind { saved, percent, left, halfway, month, put }

/// One line about the Goal with [goalId]: only what its words need.
typedef GoalLine = ({
  String goalId,
  GoalLineKind kind,

  /// The amount it names, if any, and whether that is converted (≈).
  Money? amount,
  bool about,

  /// The target of [GoalLineKind.saved].
  Money? target,
  int percent,
});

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
    this.goal,
  });

  /// Fixed for the same thing at the same time, so planning again gives the
  /// same ids.
  final int id;
  final DateTime at;
  final ReminderKind kind;

  /// The rule's, the Credit Card's or the Goal's name.
  final String subject;

  /// How many days before [day] this fires; 0 is the day itself.
  final int daysBefore;

  /// The Occurrence or Due Day it is about.
  final CalendarDay? day;

  /// Only of a [ReminderKind.goal].
  final GoalLine? goal;

  @override
  bool operator ==(Object other) =>
      other is Reminder &&
      other.id == id &&
      other.at == at &&
      other.kind == kind &&
      other.subject == subject &&
      other.daysBefore == daysBefore &&
      other.day == day &&
      other.goal == goal;

  @override
  int get hashCode => Object.hash(id, at, kind, subject, daysBefore, day, goal);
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

  /// Tells now what came of reading a receipt (ADR 0061). [replaceAll] leaves
  /// it be.
  Future<void> showReading(
    String jobId, {
    required String title,
    required String body,
  });

  /// Calls [goal] or [reading] with what the tapped notification was about,
  /// also when that tap started the app.
  Future<void> onTapped({
    required void Function(String goalId) goal,
    required void Function(String jobId) reading,
  });
}

/// The hour of the morning Reminders fire.
const reminderHour = 9;

/// The hour a Goal's progress note comes, well inside the day.
const goalNoteHour = 11;

/// How many Occurrences ahead of a rule are planned, and how many weeks or
/// months of a Goal.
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
/// - for an [inbox] with something in it, one Reminder at each of its times, the
///   first time that comes after `since`, when something last came in. Then
///   nothing more until something new comes (ADR 0067);
/// - for each Goal in [goals] whose notes are on: at the start of each week or
///   month, or for one by a date, one progress note a week (ADR 0054).
///
/// When there are too many, those of Goals are the ones left out.
/// A moment already past is left out. Run it again whenever a rule, a
/// balance or the Inbox changes: a card paid off disappears from the plan, so
/// its Reminder is cancelled.
List<Reminder> planReminders({
  required DateTime now,
  required List<RecurringRule> rules,
  required List<CardDue> cards,
  ({DateTime since, List<InboxTime> times})? inbox,
  List<GoalProgress> goals = const [],
}) {
  final today = CalendarDay.of(now);
  final plan = <Reminder>[];

  DateTime moment(CalendarDay day, int hour, [int minute = 0]) => now.isUtc
      ? DateTime.utc(day.year, day.month, day.day, hour, minute)
      : DateTime(day.year, day.month, day.day, hour, minute);

  void add(
    ReminderKind kind,
    String key,
    CalendarDay day, {
    String subject = '',
    int daysBefore = 0,
    CalendarDay? about,
    GoalLine? goal,
    int hour = reminderHour,
    int minute = 0,
  }) {
    final at = moment(day, hour, minute);
    if (!at.isAfter(now)) return;
    plan.add(
      Reminder(
        id: notificationId('$kind/$key/$day'),
        at: at,
        kind: kind,
        subject: subject,
        daysBefore: daysBefore,
        day: about,
        goal: goal,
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
  if (inbox case (:final since, :final times)) {
    final from = now.isUtc ? since.toUtc() : since.toLocal();
    final day = CalendarDay.of(from);
    for (final (:hour, :minute) in times.toSet()) {
      add(
        ReminderKind.inbox,
        '$hour:$minute',
        moment(day, hour, minute).isAfter(from) ? day : day.plusDays(1),
        hour: hour,
        minute: minute,
      );
    }
  }
  int byTime(Reminder a, Reminder b) => a.at.compareTo(b.at);
  final bills = (plan..sort(byTime)).take(maxReminders).toList();
  plan.clear();

  for (final g in goals) {
    if (!g.goal.notes) continue;
    void note(CalendarDay day, GoalLine line, int hour) => add(
      ReminderKind.goal,
      g.goal.id,
      day,
      subject: g.goal.name,
      goal: line,
      hour: hour,
    );
    if (g.goal.every case final every?) {
      // This one's own start counts while its 9 o'clock is still to come.
      var first = g.periods.first.first;
      for (var i = 0; i <= _occurrencesAhead; i++) {
        if (i > 0 || !g.periods.first.isMet) {
          note(first, _line(g, GoalLineKind.put, g.goal.target), reminderHour);
        }
        first = switch (every) {
          GoalEvery.week => first.plusDays(7),
          GoalEvery.month => first.firstOfNextMonth,
        };
      }
      continue;
    }
    // One fixed day of the week for each Goal, so its notes are always 7 days
    // apart however often this is planned.
    final aMonday = CalendarDay(2024, 1, 1);
    final weekday = notificationId(g.goal.id) % 7;
    var slot = today.plusDays((weekday - aMonday.daysUntil(today)) % 7);
    if (!moment(slot, goalNoteHour).isAfter(now)) slot = slot.plusDays(7);
    for (var i = 0; i < _occurrencesAhead; i++, slot = slot.plusDays(7)) {
      if (slot > g.goal.date!) break;
      final lines = _trueLines(g, slot);
      if (lines.isEmpty) break;
      note(
        slot,
        lines[aMonday.daysUntil(slot) ~/ 7 % lines.length],
        goalNoteHour,
      );
    }
  }
  return [...bills, ...(plan..sort(byTime)).take(maxReminders - bills.length)]
    ..sort(byTime);
}

GoalLine _line(
  GoalProgress g,
  GoalLineKind kind,
  Money? amount, {
  int percent = 0,
}) => (
  goalId: g.goal.id,
  kind: kind,
  amount: amount,
  about: g.converted && kind != GoalLineKind.put,
  target: kind == GoalLineKind.saved ? g.goal.target : null,
  percent: percent,
);

/// What can be said about a Goal by a date on [day], as far as is known now.
/// Nothing once it is Reached, before any money is in, or without a rate.
List<GoalLine> _trueLines(GoalProgress g, CalendarDay day) {
  final check = g.check;
  if (check == null ||
      check.status == GoalStatus.reached ||
      check.saved.minorUnits <= 0) {
    return const [];
  }
  final saved = check.saved.minorUnits, target = check.target.minorUnits;
  final percent = saved * 100 ~/ target;
  return [
    _line(g, GoalLineKind.saved, check.saved),
    if (percent > 0) _line(g, GoalLineKind.percent, null, percent: percent),
    _line(g, GoalLineKind.left, check.left),
    if (saved * 2 > target) _line(g, GoalLineKind.halfway, null),
    if (check.arrived.minorUnits > 0 &&
        day.firstOfMonth == check.today.firstOfMonth)
      _line(g, GoalLineKind.month, check.arrived),
  ];
}

/// A fixed 31-bit number for [key] (FNV-1a), since notifications are
/// identified by an int.
int notificationId(String key) {
  var hash = 0x811c9dc5;
  for (final unit in key.codeUnits) {
    hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
  }
  return hash & 0x7fffffff;
}
