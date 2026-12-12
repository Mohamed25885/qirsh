import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database.dart';
import '../../data/entries_repository.dart';
import '../../data/providers.dart';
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
  final today = ref.watch(clockProvider)();
  final from = CalendarDay(today.year, today.month, 1);
  final before = today.month == 12
      ? CalendarDay(today.year + 1, 1, 1)
      : CalendarDay(today.year, today.month + 1, 1);
  return ref
      .watch(entriesRepositoryProvider)
      .watchCashFlow(currency, from, before);
});

/// The latest Expenses in one currency, to link a Refund to.
final recentExpensesProvider = StreamProvider<List<ExpenseSummary>>((ref) {
  final currency = ref.watch(settingsProvider).value?.defaultCurrency;
  if (currency == null) return Stream.value([]);
  return ref.watch(entriesRepositoryProvider).watchRecentExpenses(currency);
});
