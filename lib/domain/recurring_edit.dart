import 'calendar_day.dart';
import 'recurring_rule.dart';

/// An Entry a Recurring Rule made, as an edit of the rule sees it.
typedef MadeOccurrence = ({
  String id,
  CalendarDay day,
  bool pending,
  bool deleted,
});

/// What an edit does to one live Pending occurrence: it takes the rule's new
/// values and the Paid Date [to], or is discarded when [to] is null.
typedef PendingChange = ({String id, CalendarDay? to});

/// The plan for the live Pending occurrences in [made] once [rule] is saved
/// on [today], oldest first (ADR 0023). Confirmed ones are never touched. A
/// Pending one in an earlier period than today's keeps its date. One in
/// today's period or later moves to the new schedule's date in its period,
/// unless that period has none (before a later start) or already has an
/// occurrence (a Confirmed one, a discarded one, or an older Pending one that
/// kept its place), and then it is discarded.
List<PendingChange> planRuleEdit(
  RecurringRule rule,
  CalendarDay today,
  List<MadeOccurrence> made,
) {
  int period(CalendarDay day) => rule.recurrence.periodOf(rule.start, day);
  final now = period(today);
  final taken = {
    for (final m in made)
      if (!m.pending || m.deleted) period(m.day),
  };
  final waiting = [
    for (final m in made)
      if (m.pending && !m.deleted) m,
  ]..sort((a, b) => b.day.daysUntil(a.day));
  final plan = <PendingChange>[];
  for (final m in waiting) {
    final p = period(m.day);
    if (p < now) {
      plan.add((id: m.id, to: m.day));
    } else if (p < 0 || !taken.add(p)) {
      plan.add((id: m.id, to: null));
    } else {
      plan.add((id: m.id, to: rule.recurrence.occurrence(rule.start, p)));
    }
  }
  return plan;
}
