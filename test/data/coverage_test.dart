import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/entries_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/coverage.dart';
import 'package:qirsh/domain/entry_item.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/features/entries/entries_providers.dart';

import '../helpers.dart';

Money egp(int minor) => Money(minor, 'EGP');

void main() {
  late ProviderContainer c;
  late String wallet, food;
  final paid = CalendarDay(2026, 12, 1);
  final stay = Coverage(
    CalendarDay(2026, 12, 2),
    CalendarDay(2026, 12, 6),
    CoverageUnit.nights,
  );

  setUp(() async {
    c = makeContainer();
    await c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP');
    wallet = AccountsRepository.cashWalletId('EGP');
    await c.read(accountsRepositoryProvider).cashWallet('EGP');
    food = (await latest(c, categoriesProvider.future)).first.id;
  });

  EntriesRepository repo() => c.read(entriesRepositoryProvider);
  Future<EntryItem> only() async =>
      (await latest(c, entryItemsProvider.future)).single;

  test('an Expense keeps its Coverage and its Paid Date apart', () async {
    await repo().logExpense(
      title: 'Test',
      accountId: wallet,
      amount: egp(40001),
      categoryId: food,
      paidDate: paid,
      coverage: stay,
    );
    final e = await only();
    expect(e.paidDate, paid);
    expect(e.coverage, stay);
    expect(e.coverage!.count, 4);
    expect(e.spread!.map((s) => s.share.minorUnits), [
      10001,
      10000,
      10000,
      10000,
    ]);
  });

  test('the balance drops by the full amount on the Paid Date', () async {
    await repo().logExpense(
      title: 'Test',
      accountId: wallet,
      amount: egp(40001),
      categoryId: food,
      paidDate: paid,
      coverage: stay,
    );
    final balance = (await latest(
      c,
      balancesProvider.future,
    )).firstWhere((b) => b.account.id == wallet).balance;
    expect(balance, egp(-40001));
  });

  test('an Expense with no Coverage has no Spread', () async {
    await repo().logExpense(
      title: 'Test',
      accountId: wallet,
      amount: egp(100),
      categoryId: food,
      paidDate: paid,
    );
    final e = await only();
    expect(e.coverage, isNull);
    expect(e.spread, isNull);
  });

  test('update sets, switches and clears Coverage', () async {
    final id = await repo().logExpense(
      title: 'Test',
      accountId: wallet,
      amount: egp(500),
      categoryId: food,
      paidDate: paid,
    );
    await repo().update(id, coverage: stay);
    expect((await only()).coverage, stay);
    final days = stay.withUnit(CoverageUnit.days);
    await repo().update(id, coverage: days);
    expect((await only()).coverage!.count, 5);
    // Not touching Coverage leaves it alone.
    await repo().update(id, amount: egp(600));
    expect((await only()).coverage, days);
    await repo().update(id, clearCoverage: true);
    expect((await only()).coverage, isNull);
  });

  test('only an Expense can have Coverage', () async {
    final id = await repo().logIncome(
      title: 'Test',
      accountId: wallet,
      amount: egp(500),
      paidDate: paid,
    );
    expect(() => repo().update(id, coverage: stay), throwsArgumentError);
    expect(() => repo().update(id, clearCoverage: true), throwsArgumentError);
  });

  test('a bad stored Coverage reads as none instead of throwing', () async {
    final id = await repo().logExpense(
      title: 'Test',
      accountId: wallet,
      amount: egp(500),
      categoryId: food,
      paidDate: paid,
      coverage: stay,
    );
    // An end before the start, as a bad sync or hand edit could leave it.
    final db = c.read(databaseProvider);
    await db.customStatement(
      "UPDATE entries SET coverage_end = '2026-12-01' WHERE id = '$id'",
    );
    expect((await only()).coverage, isNull);
  });
}
