import 'calendar_day.dart';

/// What a Recurring Rule counts in. Weekly is one week, and a year is twelve
/// months.
enum RecurrenceUnit { days, weeks, months, years }

/// How often a Recurring Rule repeats: every [every] [unit]s (ADR 0023).
///
/// Dates are worked out from the rule's start day, never from the previous
/// occurrence, so a rule that starts on the 31st lands on the last day of a
/// short month and is back on the 31st the month after, instead of drifting
/// down to the 28th for good.
class Recurrence {
  const Recurrence(this.unit, [this.every = 1]) : assert(every >= 1);

  final RecurrenceUnit unit;
  final int every;

  bool get _inMonths =>
      unit == RecurrenceUnit.months || unit == RecurrenceUnit.years;

  /// How many months (or days) one step moves.
  int get _step => switch (unit) {
    RecurrenceUnit.days => every,
    RecurrenceUnit.weeks => every * 7,
    RecurrenceUnit.months => every,
    RecurrenceUnit.years => every * 12,
  };

  /// The [k]-th occurrence of a rule that starts on [start]; 0 is the start.
  CalendarDay occurrence(CalendarDay start, int k) {
    if (!_inMonths) return start.plusDays(k * _step);
    final months = start.year * 12 + (start.month - 1) + k * _step;
    return CalendarDay.clamped(months ~/ 12, months % 12 + 1, start.day);
  }

  /// Occurrences from [from] to [to], both included, oldest first. None come
  /// before [start].
  List<CalendarDay> between(
    CalendarDay start,
    CalendarDay from,
    CalendarDay to,
  ) {
    final found = <CalendarDay>[];
    for (var k = _firstIndexNear(start, from); ; k++) {
      final day = occurrence(start, k);
      if (day > to) return found;
      if (day >= from) found.add(day);
    }
  }

  /// The first occurrence on or after [from]. Never null: a rule has no end.
  CalendarDay nextOnOrAfter(CalendarDay start, CalendarDay from) {
    for (var k = _firstIndexNear(start, from); ; k++) {
      final day = occurrence(start, k);
      if (day >= from) return day;
    }
  }

  /// The occurrence closest to [day], the earlier one on a tie. It can fall
  /// before [start]. A rule whose schedule changes keeps what it made on the
  /// old dates by mapping each to its nearest new date (ADR 0023).
  CalendarDay nearest(CalendarDay start, CalendarDay day) {
    var k = _firstIndexNear(start, day);
    while (occurrence(start, k) < day) {
      k++;
    }
    final after = occurrence(start, k);
    final before = occurrence(start, k - 1);
    return day.daysUntil(after) < before.daysUntil(day) ? after : before;
  }

  /// An index at or just before the first occurrence on or after [from], so
  /// a window long after the start doesn't walk from the start.
  int _firstIndexNear(CalendarDay start, CalendarDay from) {
    if (from <= start) return 0;
    final gone = _inMonths
        ? (from.year - start.year) * 12 + from.month - start.month
        : start.daysUntil(from);
    final k = gone ~/ _step - 1;
    return k < 0 ? 0 : k;
  }
}
