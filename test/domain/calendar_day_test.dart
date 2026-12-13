import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/domain/calendar_day.dart';

void main() {
  test('a calendar day renders as yyyy-mm-dd', () {
    expect(CalendarDay(2026, 3, 5).toString(), '2026-03-05');
  });

  test('a DateTime gives its own calendar day, whatever the time', () {
    expect(
      CalendarDay.of(DateTime(2026, 12, 12, 23, 59)),
      CalendarDay(2026, 12, 12),
    );
  });

  test('a day that does not exist is refused', () {
    expect(() => CalendarDay(2026, 2, 30), throwsArgumentError);
    expect(() => CalendarDay(2026, 13, 1), throwsArgumentError);
  });

  test('a yyyy-mm-dd string parses back to its day', () {
    expect(CalendarDay.parse('2026-03-05'), CalendarDay(2026, 3, 5));
    expect(() => CalendarDay.parse('2026-02-30'), throwsArgumentError);
    expect(() => CalendarDay.parse('nonsense'), throwsFormatException);
  });

  test('the month starts and ends on whole days, across a new year', () {
    final day = CalendarDay(2026, 12, 12);
    expect(day.firstOfMonth, CalendarDay(2026, 12, 1));
    expect(day.firstOfNextMonth, CalendarDay(2027, 1, 1));
    expect(CalendarDay(2026, 3, 31).firstOfNextMonth, CalendarDay(2026, 4, 1));
  });

  test('days add and count across month, year and leap-day boundaries', () {
    expect(CalendarDay(2026, 1, 31).plusDays(1), CalendarDay(2026, 2, 1));
    expect(CalendarDay(2026, 12, 31).plusDays(1), CalendarDay(2027, 1, 1));
    expect(CalendarDay(2028, 2, 28).plusDays(1), CalendarDay(2028, 2, 29));
    expect(CalendarDay(2026, 3, 1).plusDays(-1), CalendarDay(2026, 2, 28));
    expect(CalendarDay(2026, 12, 2).daysUntil(CalendarDay(2026, 12, 6)), 4);
    expect(CalendarDay(2026, 12, 6).daysUntil(CalendarDay(2026, 12, 2)), -4);
    expect(CalendarDay(2028, 2, 28).daysUntil(CalendarDay(2028, 3, 1)), 2);
    expect(CalendarDay(2026, 12, 30).daysUntil(CalendarDay(2027, 1, 2)), 3);
  });
}
