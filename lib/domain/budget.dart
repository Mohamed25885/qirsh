import 'calendar_day.dart';

/// What a monthly limit is on (GLOSSARY: Category Limit covers a Category or
/// a Tag).
enum LimitKind { category, tag }

/// The key a Monthly Budget is kept under: the calendar month, `yyyy-mm`.
String monthKey(CalendarDay day) =>
    '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}';

/// Days from [day] to the end of its month, today included.
int daysLeftInMonth(CalendarDay day) {
  final last = DateTime.utc(day.year, day.month + 1, 0).day;
  return last - day.day + 1;
}

/// The most one day may cost to stay within a Monthly Budget: what is left
/// spread over the days left, rounded down to whole units of the currency.
int dailyCapMinor(int leftMinor, int daysLeft, int decimals) {
  if (leftMinor <= 0 || daysLeft <= 0) return 0;
  final unit = _pow10(decimals);
  return (leftMinor ~/ (daysLeft * unit)) * unit;
}

int _pow10(int n) {
  var v = 1;
  for (var i = 0; i < n; i++) {
    v *= 10;
  }
  return v;
}

/// Spending of one month in the Default Currency, for the Monthly Budget and
/// the Limits. Amounts are in the currency's smallest unit; a Refund is
/// negative spending, so it lowers its Category's figure.
class BudgetSpend {
  BudgetSpend({
    required this.currency,
    this.confirmedOut = 0,
    this.pendingOut = 0,
    Map<String, int>? categoryConfirmed,
    Map<String, int>? categoryPending,
    Map<String, int>? tagConfirmed,
    Map<String, int>? tagPending,
  }) : categoryConfirmed = categoryConfirmed ?? {},
       categoryPending = categoryPending ?? {},
       tagConfirmed = tagConfirmed ?? {},
       tagPending = tagPending ?? {};

  final String currency;

  /// Money out (Expenses less Refunds) this month: confirmed, and Pending
  /// projected.
  int confirmedOut;
  int pendingOut;

  /// By Category id, and by Tag id.
  final Map<String, int> categoryConfirmed;
  final Map<String, int> categoryPending;
  final Map<String, int> tagConfirmed;
  final Map<String, int> tagPending;
}
