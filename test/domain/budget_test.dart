import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/domain/budget.dart';
import 'package:qirsh/domain/calendar_day.dart';

void main() {
  test('a month key is the calendar month as yyyy-mm', () {
    expect(monthKey(CalendarDay(2026, 12, 13)), '2026-12');
    expect(monthKey(CalendarDay(2026, 3, 9)), '2026-03');
    expect(monthKey(CalendarDay(2027, 1, 1)), '2027-01');
  });

  test('days left in the month count today', () {
    expect(daysLeftInMonth(CalendarDay(2026, 12, 13)), 19);
    expect(daysLeftInMonth(CalendarDay(2026, 12, 1)), 31);
    expect(daysLeftInMonth(CalendarDay(2026, 12, 31)), 1);
    expect(daysLeftInMonth(CalendarDay(2026, 2, 1)), 28);
    // A leap year's February.
    expect(daysLeftInMonth(CalendarDay(2028, 2, 1)), 29);
  });

  test('the daily cap rounds down to whole units of the currency', () {
    // EGP 4,150 over 19 days is EGP 218.42 a day: EGP 218.
    expect(dailyCapMinor(415000, 19, 2), 21800);
    // A currency with no cents: JPY 1,000 over 19 days is JPY 52.
    expect(dailyCapMinor(1000, 19, 0), 52);
    // Nothing left, no days left: nothing a day.
    expect(dailyCapMinor(0, 19, 2), 0);
    expect(dailyCapMinor(-5000, 19, 2), 0);
    expect(dailyCapMinor(415000, 0, 2), 0);
  });
}
