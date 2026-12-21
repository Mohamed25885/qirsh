import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/budgets_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/data/tables.dart';
import 'package:qirsh/domain/budget.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/rate.dart';
import 'package:qirsh/features/budgets/budgets_providers.dart';
import 'package:qirsh/features/entries/entries_providers.dart';

import '../helpers.dart';

Money egp(int pounds) => Money(pounds * 100, 'EGP');
final today = CalendarDay(2026, 12, 13);
final monthStart = today.firstOfMonth;
final monthEnd = today.firstOfNextMonth;

void main() {
  late ProviderContainer c;
  late String foodId;
  late String shoppingId;
  late String startId;
  late String wallet;

  setUp(() async {
    c = makeContainer(clock: FakeClock()..now = DateTime(2026, 12, 13, 9));
    await c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP');
    final categories = await latest(c, categoriesProvider.future);
    foodId = categories.firstWhere((x) => x.builtIn == 'food').id;
    shoppingId = categories.firstWhere((x) => x.builtIn == 'shopping').id;
    startId = stableId('category/lodging');
    wallet = AccountsRepository.cashWalletId('EGP');
  });

  test('the Monthly Budget is set, updated, removed and set again', () async {
    final repo = c.read(budgetsRepositoryProvider);
    final month = monthKey(today);
    expect(await repo.watchMonthlyBudget(month).first, isNull);
    expect(
      () => repo.setMonthlyBudget(month: month, amount: Money(0, 'EGP')),
      throwsArgumentError,
    );
    await repo.setMonthlyBudget(month: month, amount: egp(12000));
    var budget = await repo.watchMonthlyBudget(month).first;
    expect(budget!.id, BudgetsRepository.monthlyBudgetId(month));
    expect(budget.amount, 1200000);
    expect(budget.currency, 'EGP');
    await repo.setMonthlyBudget(month: month, amount: egp(9000));
    budget = await repo.watchMonthlyBudget(month).first;
    expect(budget!.amount, 900000);
    await repo.removeMonthlyBudget(month);
    expect(await repo.watchMonthlyBudget(month).first, isNull);
    // The same record comes back on every phone.
    await repo.setMonthlyBudget(month: month, amount: egp(10000));
    budget = await repo.watchMonthlyBudget(month).first;
    expect(budget!.id, BudgetsRepository.monthlyBudgetId(month));
    expect(budget.amount, 1000000);
  });

  test('Limits are one per target, set, updated and removed', () async {
    final repo = c.read(budgetsRepositoryProvider);
    await repo.setLimit(kind: LimitKind.category, targetId: foodId, amount: egp(1500));
    await repo.setLimit(kind: LimitKind.category, targetId: shoppingId, amount: egp(1000));
    final tag = await c.read(tagsRepositoryProvider).add('takeaway');
    await repo.setLimit(kind: LimitKind.tag, targetId: tag, amount: egp(800));
    var limits = await repo.watchLimits().first;
    expect(limits, hasLength(3));
    final foodLimit = limits.firstWhere(
      (l) => l.kind == LimitKind.category && l.targetId == foodId,
    );
    expect(foodLimit.id, BudgetsRepository.limitId(LimitKind.category, foodId));
    expect(foodLimit.amount, 150000);
    await repo.setLimit(kind: LimitKind.category, targetId: foodId, amount: egp(1200));
    limits = await repo.watchLimits().first;
    expect(limits, hasLength(3));
    expect(
      limits
          .firstWhere(
            (l) => l.kind == LimitKind.category && l.targetId == foodId,
          )
          .amount,
      120000,
    );
    await repo.removeLimit(LimitKind.tag, tag);
    limits = await repo.watchLimits().first;
    expect(limits, hasLength(2));
    expect(limits.where((l) => l.kind == LimitKind.tag), isEmpty);
    // A removed Limit can be set again on its own record.
    await repo.setLimit(kind: LimitKind.tag, targetId: tag, amount: egp(500));
    limits = await repo.watchLimits().first;
    expect(limits, hasLength(3));
  });

  test('spending counts confirmed and Pending apart, by Category and by Tag', () async {
    final entries = c.read(entriesRepositoryProvider);
    final repo = c.read(budgetsRepositoryProvider);
    final tag = await c.read(tagsRepositoryProvider).add('takeaway');
    await entries.logExpense(
      title: 'Groceries',
      accountId: wallet,
      amount: egp(120),
      categoryId: foodId,
      paidDate: today,
    );
    await entries.logExpense(
      title: 'Takeaway',
      accountId: wallet,
      amount: egp(60),
      categoryId: foodId,
      paidDate: today,
      tagIds: {tag},
    );
    await entries.logPendingExpense(
      title: 'Pending groceries',
      accountId: wallet,
      amount: egp(40),
      categoryId: foodId,
      paidDate: today,
    );
    final spend = await repo
        .watchSpending(currency: 'EGP', from: monthStart, before: monthEnd)
        .first;
    expect(spend.confirmedOut, 18000);
    expect(spend.pendingOut, 4000);
    expect(spend.categoryConfirmed[foodId], 18000);
    expect(spend.categoryPending[foodId], 4000);
    expect(spend.tagConfirmed[tag], 6000);
    expect(spend.tagPending, isEmpty);
    expect(spend.categoryConfirmed[shoppingId], isNull);
  });

  test('a Refund lowers its linked Expense Category, else its own', () async {
    final entries = c.read(entriesRepositoryProvider);
    final repo = c.read(budgetsRepositoryProvider);
    final expense = await entries.logExpense(
      title: 'Shoes',
      accountId: wallet,
      amount: egp(300),
      categoryId: shoppingId,
      paidDate: today,
    );
    await entries.logRefund(
      title: 'Shoes returned',
      accountId: wallet,
      amount: egp(100),
      paidDate: today,
      refundOfEntryId: expense,
    );
    await entries.logRefund(
      title: 'Lunch refund',
      accountId: wallet,
      amount: egp(20),
      categoryId: foodId,
      paidDate: today,
    );
    final spend = await repo
        .watchSpending(currency: 'EGP', from: monthStart, before: monthEnd)
        .first;
    expect(spend.confirmedOut, 18000);
    expect(spend.categoryConfirmed[shoppingId], 20000);
    expect(spend.categoryConfirmed[foodId], -2000);
  });

  test('entries outside the month do not count', () async {
    final entries = c.read(entriesRepositoryProvider);
    final repo = c.read(budgetsRepositoryProvider);
    await entries.logExpense(
      title: 'Last month',
      accountId: wallet,
      amount: egp(50),
      categoryId: foodId,
      paidDate: CalendarDay(2026, 11, 30),
    );
    await entries.logExpense(
      title: 'First of the month',
      accountId: wallet,
      amount: egp(30),
      categoryId: foodId,
      paidDate: monthStart,
    );
    await entries.logExpense(
      title: 'Next month',
      accountId: wallet,
      amount: egp(70),
      categoryId: foodId,
      paidDate: monthEnd,
    );
    final spend = await repo
        .watchSpending(currency: 'EGP', from: monthStart, before: monthEnd)
        .first;
    expect(spend.confirmedOut, 3000);
    expect(spend.categoryConfirmed[foodId], 3000);
  });

  test('a foreign currency Expense converts with its Day’s Rate', () async {
    final accounts = c.read(accountsRepositoryProvider);
    final usd = await accounts.createCashWallet(currency: 'USD');
    final entries = c.read(entriesRepositoryProvider);
    final repo = c.read(budgetsRepositoryProvider);
    await entries.logExpense(
      title: 'Books',
      accountId: usd,
      amount: Money(1000, 'USD'),
      categoryId: shoppingId,
      paidDate: today,
      dayRate: DayRate(Rate.tryParse('50')!, 'EGP', RateKind.manual),
    );
    final spend = await repo
        .watchSpending(currency: 'EGP', from: monthStart, before: monthEnd)
        .first;
    expect(spend.confirmedOut, 50000);
    expect(spend.categoryConfirmed[shoppingId], 50000);
  });

  test('deleting a Category or a Tag removes its Limit', () async {
    final repo = c.read(budgetsRepositoryProvider);
    final categories = c.read(categoriesRepositoryProvider);
    final tags = c.read(tagsRepositoryProvider);
    final tag = await tags.add('takeaway');
    await repo.setLimit(kind: LimitKind.category, targetId: startId, amount: egp(2000));
    await repo.setLimit(kind: LimitKind.tag, targetId: tag, amount: egp(800));
    await categories.delete(startId, moveTo: foodId);
    await tags.delete(tag);
    expect(await repo.watchLimits().first, isEmpty);
  });
}
