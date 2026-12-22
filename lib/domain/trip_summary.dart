import 'money.dart';
import 'trip.dart';

/// A Trip's cost by Category (null for none), the largest first. Refunds are
/// taken from their Expense's Category.
List<({String? categoryId, Money amount})> tripByCategory(TripTotals totals) {
  final sums = <String?, int>{};
  for (final s in totals.spends) {
    sums[s.categoryId] = (sums[s.categoryId] ?? 0) + s.amount.minorUnits;
  }
  final rows = [
    for (final MapEntry(:key, :value) in sums.entries)
      if (value != 0) (categoryId: key, amount: Money(value, totals.currency)),
  ];
  return rows..sort((a, b) => b.amount.minorUnits - a.amount.minorUnits);
}

/// What was spent in each country on the Trip's own days, and how many of the
/// days were in it, the most expensive first. Pre-trip Expenses are left out:
/// they were paid at home. [countryOf] gives the country of a time zone.
///
/// Each day is in the country last paid in that day, else that of the day
/// before (of the first one known, at the start). An Expense whose place
/// isn't known counts in its day's country. Empty when none is known at all.
/// [trip] is over, so it has a last day.
List<({String country, int days, Money amount})> tripByCountry(
  Trip trip,
  TripTotals totals,
  String? Function(String timeZone) countryOf,
) {
  final lastDay = trip.lastDay!;
  final length = trip.start.daysUntil(lastDay) + 1;
  final spends = [
    for (final s in totals.spends)
      if (s.part != TripPart.preTrip) s,
  ];
  int dayOf(TripSpend s) => trip.start.daysUntil(s.day).clamp(0, length - 1);
  // What was paid once it was over, back home, says nothing.
  String? placeOf(TripSpend s) => s.localTime == null || lastDay < s.day
      ? null
      : countryOf(s.localTime!.zone);

  final known = List<String?>.filled(length, null);
  final latest = List.filled(length, '');
  for (final s in spends) {
    // A Refund only takes away: it says nothing new about where the day was.
    if (s.amount.minorUnits < 0) continue;
    final place = placeOf(s), day = dayOf(s);
    if (place != null && s.localTime!.clock.compareTo(latest[day]) > 0) {
      known[day] = place;
      latest[day] = s.localTime!.clock;
    }
  }
  final first = known.nonNulls.firstOrNull;
  if (first == null) return const [];
  var last = first;
  final days = [for (final k in known) last = k ?? last];

  final sums = <String, int>{};
  for (final s in spends) {
    final country = placeOf(s) ?? days[dayOf(s)];
    sums[country] = (sums[country] ?? 0) + s.amount.minorUnits;
  }
  return [
    for (final country in {...days, ...sums.keys})
      (
        country: country,
        days: days.where((d) => d == country).length,
        amount: Money(sums[country] ?? 0, totals.currency),
      ),
  ]..sort((a, b) => b.amount.minorUnits - a.amount.minorUnits);
}
