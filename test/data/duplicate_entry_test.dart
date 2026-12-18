import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/coverage.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/features/entries/entries_providers.dart';

import '../helpers.dart';

void main() {
  late ProviderContainer c;
  late String wallet, food, tag;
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
    tag = await c.read(tagsRepositoryProvider).add('work');
  });

  test('Duplicate copies the Entry with today, a new id and stamp', () async {
    final repo = c.read(entriesRepositoryProvider);
    final id = await repo.logExpense(
      title: 'Uber home',
      description: 'late',
      accountId: wallet,
      amount: Money(14000, 'EGP'),
      categoryId: food,
      paidDate: CalendarDay(2026, 12, 1),
      tagIds: {tag},
      coverage: stay,
    );
    final copy = await repo.duplicate(id);
    final items = await latest(c, entryItemsProvider.future);
    expect(items, hasLength(2));
    final a = items.firstWhere((e) => e.id == id);
    final b = items.firstWhere((e) => e.id == copy);
    expect(copy, isNot(id));
    expect(b.paidDate, CalendarDay(2026, 12, 12));
    expect(a.paidDate, CalendarDay(2026, 12, 1));
    expect(b.title, a.title);
    expect(b.description, a.description);
    expect(b.amount, a.amount);
    expect(b.categoryId, a.categoryId);
    expect(b.tagIds, {tag});
    expect(b.coverage, stay);
    expect(b.legs.single.accountId, wallet);
  });

  test('Duplicate refuses an Entry that is not there', () {
    expect(
      c.read(entriesRepositoryProvider).duplicate('nope'),
      throwsArgumentError,
    );
  });
}
