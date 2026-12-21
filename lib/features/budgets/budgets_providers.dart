import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/budgets_repository.dart';
import '../../data/database.dart';
import '../../data/providers.dart';
import '../../domain/budget.dart';
import '../../domain/calendar_day.dart';
import '../../domain/money.dart';
import '../entries/entries_providers.dart';

final budgetsRepositoryProvider = Provider(
  (ref) => BudgetsRepository(
    ref.watch(databaseProvider),
    ref.watch(hlcClockProvider),
    ref.watch(ratesRepositoryProvider),
  ),
);

/// Today, as a calendar day, for the month's budget and limits.
final currentMonthDayProvider = Provider(
  (ref) => CalendarDay.of(ref.watch(clockProvider)()),
);

final currentMonthKeyProvider = Provider(
  (ref) => monthKey(ref.watch(currentMonthDayProvider)),
);

/// This month's Monthly Budget, when it is in the Default Currency.
final monthlyBudgetProvider = StreamProvider<MonthlyBudget?>((ref) {
  final currency = ref.watch(settingsProvider).value?.defaultCurrency;
  if (currency == null) return Stream.value(null);
  final month = ref.watch(currentMonthKeyProvider);
  return ref
      .watch(budgetsRepositoryProvider)
      .watchMonthlyBudget(month)
      .map((b) => b != null && b.currency == currency ? b : null);
});

final limitsProvider = StreamProvider<List<Limit>>(
  (ref) => ref.watch(budgetsRepositoryProvider).watchLimits(),
);

/// This month's confirmed and Pending spending in the Default Currency.
final monthSpendProvider = StreamProvider<BudgetSpend?>((ref) {
  final currency = ref.watch(settingsProvider).value?.defaultCurrency;
  if (currency == null) return Stream.value(null);
  final today = ref.watch(currentMonthDayProvider);
  return ref
      .watch(budgetsRepositoryProvider)
      .watchSpending(
        currency: currency,
        from: today.firstOfMonth,
        before: today.firstOfNextMonth,
      );
});

/// A live Limit with this month's confirmed and Pending spending for its
/// target, in the smallest unit of its currency.
class LimitRowData {
  const LimitRowData({
    required this.kind,
    required this.targetId,
    required this.limit,
    required this.spent,
    required this.pending,
  });

  final LimitKind kind;
  final String targetId;
  final Money limit;
  final int spent;
  final int pending;

  int get leftMinor => limit.minorUnits - spent;
  bool get over => leftMinor < 0;
}

/// The Limits in the Default Currency, in the user's own order: Categories
/// first, then Tags.
final limitRowsProvider = Provider<List<LimitRowData>>((ref) {
  final currency = ref.watch(settingsProvider).value?.defaultCurrency;
  if (currency == null) return const [];
  final limits = ref.watch(limitsProvider).value ?? const <Limit>[];
  final spend = ref.watch(monthSpendProvider).value;
  final categories = ref.watch(categoriesProvider).value ?? const <Category>[];
  final tags = ref.watch(tagsProvider).value ?? const <Tag>[];
  final live = [
    for (final l in limits)
      if (l.currency == currency) l,
  ];
  final rows = <LimitRowData>[];
  for (final c in categories) {
    final l = live
        .where((x) => x.kind == LimitKind.category && x.targetId == c.id)
        .firstOrNull;
    if (l == null) continue;
    rows.add(
      LimitRowData(
        kind: LimitKind.category,
        targetId: c.id,
        limit: Money(l.amount, l.currency),
        spent: spend?.categoryConfirmed[c.id] ?? 0,
        pending: spend?.categoryPending[c.id] ?? 0,
      ),
    );
  }
  for (final t in tags) {
    final l = live
        .where((x) => x.kind == LimitKind.tag && x.targetId == t.id)
        .firstOrNull;
    if (l == null) continue;
    rows.add(
      LimitRowData(
        kind: LimitKind.tag,
        targetId: t.id,
        limit: Money(l.amount, l.currency),
        spent: spend?.tagConfirmed[t.id] ?? 0,
        pending: spend?.tagPending[t.id] ?? 0,
      ),
    );
  }
  return rows;
});
