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
}
