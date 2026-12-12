import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database.dart';
import '../../data/entries_repository.dart';
import '../../data/providers.dart';
import '../../data/rates_repository.dart';
import '../../domain/calendar_day.dart';
import '../../domain/ledger.dart';

/// Every Category, live, for the Expense form.
final categoriesProvider = StreamProvider<List<Category>>(
  (ref) => ref.watch(categoriesRepositoryProvider).watchAll(),
);

/// Home's money in, money out and External inflows for the current calendar
/// month, in the Default Currency. Empty until onboarding is done.
// shortcut: this calendar month only; Home's Today / Week / Month chips and
// other currencies come with Reports.
final thisMonthCashFlowProvider = StreamProvider<CashFlow?>((ref) {
  final currency = ref.watch(settingsProvider).value?.defaultCurrency;
  if (currency == null) return Stream.value(null);
  final today = CalendarDay.of(ref.watch(clockProvider)());
  return ref
      .watch(entriesRepositoryProvider)
      .watchCashFlow(currency, today.firstOfMonth, today.firstOfNextMonth);
});

/// The latest Expenses in one currency, to link a Refund to.
final recentExpensesProvider =
    StreamProvider.family<List<ExpenseSummary>, String>(
      (ref, currency) =>
          ref.watch(entriesRepositoryProvider).watchRecentExpenses(currency),
    );

/// The latest rate from the Default Currency to the Display Currency, for the
/// equivalent shown next to Home's totals (ADR 0004). Null when no Display
/// Currency is set or no rate is known.
final displayRateProvider = FutureProvider<RateLookup?>((ref) {
  final settings = ref.watch(settingsProvider).value;
  final display = settings?.displayCurrency;
  if (display == null) return null;
  return ref
      .watch(ratesRepositoryProvider)
      .latest(settings!.defaultCurrency, display);
});
