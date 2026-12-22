/// A day on the calendar, with no time or time zone, such as a Paid Date.
/// It renders as `yyyy-mm-dd`, which also sorts in date order.
final class CalendarDay {
  CalendarDay(this.year, this.month, this.day) {
    final normalised = DateTime.utc(year, month, day);
    if (normalised.year != year ||
        normalised.month != month ||
        normalised.day != day) {
      throw ArgumentError('Not a calendar day: $year-$month-$day');
    }
  }

  /// The calendar day [dateTime] falls on, in its own time zone.
  CalendarDay.of(DateTime dateTime)
    : this(dateTime.year, dateTime.month, dateTime.day);

  /// [day] of [month], or the month's last day when it is a short month: the
  /// 31st of April is the 30th, the 30th of February the 28th (the 29th in a
  /// leap year).
  factory CalendarDay.clamped(int year, int month, int day) {
    final last = DateTime.utc(year, month + 1, 0).day;
    return CalendarDay(year, month, day > last ? last : day);
  }

  /// Reads the `yyyy-mm-dd` form that [toString] writes.
  factory CalendarDay.parse(String text) {
    final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(text);
    if (m == null) throw FormatException('Not a calendar day', text);
    return CalendarDay(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
  }

  final int year;
  final int month;
  final int day;

  /// The first day of this day's month.
  CalendarDay get firstOfMonth => CalendarDay(year, month, 1);

  /// The first day of the month after this day's.
  CalendarDay get firstOfNextMonth => month == 12
      ? CalendarDay(year + 1, 1, 1)
      : CalendarDay(year, month + 1, 1);

  /// The first day of this day's week, when weeks start on [firstWeekday].
  CalendarDay firstOfWeek(int firstWeekday) => plusDays(
    -((DateTime.utc(year, month, day).weekday - firstWeekday) % 7),
  );

  /// The first day on or after this one that is [dayOfMonth] of its month,
  /// clamped to the month's last day (a Statement or Due Day of 31 falls on
  /// the 28th in February).
  CalendarDay nextDayOfMonth(int dayOfMonth) {
    final here = CalendarDay.clamped(year, month, dayOfMonth);
    if (here >= this) return here;
    final next = firstOfNextMonth;
    return CalendarDay.clamped(next.year, next.month, dayOfMonth);
  }

  /// The day [days] after this one (before, when negative).
  CalendarDay plusDays(int days) =>
      CalendarDay.of(DateTime.utc(year, month, day + days));

  /// How many days from this day to [other]; negative when [other] is
  /// earlier. Counted on UTC dates, so no time zone or clock change moves it.
  int daysUntil(CalendarDay other) => DateTime.utc(
    other.year,
    other.month,
    other.day,
  ).difference(DateTime.utc(year, month, day)).inDays;

  bool operator >(CalendarDay other) => daysUntil(other) < 0;
  bool operator >=(CalendarDay other) => daysUntil(other) <= 0;
  bool operator <=(CalendarDay other) => daysUntil(other) >= 0;
  bool operator <(CalendarDay other) => daysUntil(other) > 0;

  @override
  bool operator ==(Object other) =>
      other is CalendarDay &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() =>
      '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}'
      '-${day.toString().padLeft(2, '0')}';
}
