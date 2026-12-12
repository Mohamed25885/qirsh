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

  final int year;
  final int month;
  final int day;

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
