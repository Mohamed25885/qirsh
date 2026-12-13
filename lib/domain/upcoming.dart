import 'calendar_day.dart';
import 'recurring_rule.dart';
import 'reminders.dart';

/// One line of Home's Upcoming section: a rule's next Occurrence, or the Due
/// Day of a Credit Card that still owes something. Exactly one of [rule] and
/// [card] is set.
final class UpcomingItem {
  const UpcomingItem.rule(this.day, RecurringRule this.rule) : card = null;
  const UpcomingItem.card(this.day, CardDue this.card) : rule = null;

  final CalendarDay day;
  final RecurringRule? rule;
  final CardDue? card;
}

/// What is coming, soonest first: each rule's next Occurrence within
/// [withinDays] of [today], and each owing card's next Due Day (a Due Day
/// is never more than a month away, so it needs no window). Cut to [limit].
List<UpcomingItem> upcoming({
  required CalendarDay today,
  required List<RecurringRule> rules,
  required List<CardDue> cards,
  int withinDays = 30,
  int limit = 5,
}) {
  final items = <UpcomingItem>[
    for (final rule in rules)
      if (today.daysUntil(rule.nextOnOrAfter(today)) <= withinDays)
        UpcomingItem.rule(rule.nextOnOrAfter(today), rule),
    for (final card in cards)
      if (card.owed.minorUnits > 0)
        UpcomingItem.card(today.nextDayOfMonth(card.dueDay), card),
  ];
  // Dart's sort isn't stable, so ties break on the day then the name.
  items.sort((a, b) {
    final byDay = a.day.daysUntil(b.day);
    if (byDay != 0) return -byDay;
    return (a.rule?.name ?? a.card!.name).compareTo(
      b.rule?.name ?? b.card!.name,
    );
  });
  return items.length > limit ? items.sublist(0, limit) : items;
}
