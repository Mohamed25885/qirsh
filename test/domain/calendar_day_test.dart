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
}
