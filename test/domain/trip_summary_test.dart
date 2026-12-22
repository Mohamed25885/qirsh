import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/local_time.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/trip.dart';
import 'package:qirsh/domain/trip_summary.dart';

/// A Past Trip by Category and by country (#14).
void main() {
  final trip = Trip(
    id: 't',
    name: 'Asia',
    start: CalendarDay(2026, 12, 10),
    end: CalendarDay(2026, 12, 15),
    budget: Money(100, 'USD'),
  );

  TripSpend spend(
    int amount,
    int day, {
    String? zone,
    String time = '12:00',
    String? category,
    TripPart part = TripPart.daily,
  }) => TripSpend(
    entryId: '$day$amount',
    part: part,
    amount: Money(amount, 'USD'),
    day: CalendarDay(2026, 12, day),
    categoryId: category,
    localTime: LocalTime.tryParse(time, zone),
  );

  String? countryOf(String zone) => {
    'Asia/Ho_Chi_Minh': 'VN',
    'Asia/Phnom_Penh': 'KH',
    'Africa/Cairo': 'EG',
  }[zone];

  test('by Category, the largest first, less its Refunds', () {
    final rows = tripByCategory(
      TripTotals('USD', [
        spend(10, 11, category: 'food'),
        spend(50, 11, category: 'transport'),
        spend(-20, 12, category: 'transport'),
        spend(15, 12, category: 'food'),
        spend(5, 12, category: 'gifts'),
        spend(-5, 12, category: 'gifts'),
      ]),
    );
    expect(
      [for (final r in rows) (r.categoryId, r.amount.minorUnits)],
      [('transport', 30), ('food', 25)],
    );
  });

  test('by country: a day with nothing known is where the day before was', () {
    // Newest first, as the Entries come.
    final rows = tripByCountry(
      trip,
      TripTotals('USD', [
        spend(-4, 20, zone: 'Africa/Cairo'),
        spend(7, 15, zone: 'Asia/Phnom_Penh'),
        // A refund of the morning's Expense, and an order that isn't the day's.
        spend(-1, 14, zone: 'Asia/Ho_Chi_Minh', time: '23:00'),
        spend(4, 14, zone: 'Asia/Ho_Chi_Minh', time: '08:00'),
        spend(20, 14, zone: 'Asia/Phnom_Penh', time: '19:30'),
        spend(5, 13),
        spend(30, 11, zone: 'Asia/Ho_Chi_Minh'),
        spend(2, 10),
        spend(400, 1, zone: 'Africa/Cairo', part: TripPart.preTrip),
      ]),
      countryOf,
    );
    expect(
      [for (final r in rows) (r.country, r.days, r.amount.minorUnits)],
      [('VN', 4, 40), ('KH', 2, 23)],
    );
  });

  test('by country says nothing when no place is known', () {
    expect(
      tripByCountry(trip, TripTotals('USD', [spend(5, 11)]), countryOf),
      isEmpty,
    );
  });
}
