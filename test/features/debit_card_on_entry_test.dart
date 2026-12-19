import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry_item.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/features/entries/entries_providers.dart';

import '../helpers.dart';

void main() {
  late ProviderContainer c;
  late String bankId, otherBankId, foodId, cardId, otherCardId;

  setUp(() async {
    c = makeContainer(clock: FakeClock());
    await c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP');
    final accounts = c.read(accountsRepositoryProvider);
    bankId = await accounts.createBankAccount(name: 'CIB', currency: 'EGP');
    otherBankId = await accounts.createBankAccount(
      name: 'NBE',
      currency: 'EGP',
    );
    cardId = await accounts.addDebitCard(bankId, name: 'Visa', last4: '1234');
    otherCardId = await accounts.addDebitCard(
      otherBankId,
      name: 'Meeza',
      last4: '9876',
    );
    foodId = (await latest(c, categoriesProvider.future)).first.id;
  });

  Future<String> log({String? card, String? account}) =>
      c.read(entriesRepositoryProvider).logExpense(
        title: 'Lunch',
        accountId: account ?? bankId,
        amount: Money(5000, 'EGP'),
        categoryId: foodId,
        paidDate: CalendarDay(2026, 12, 12),
        debitCardId: card,
      );

  Future<EntryItem> item(String id) async =>
      (await latest(c, entryItemsProvider.future)).firstWhere((e) => e.id == id);

  test('the card is stored and the Legs are unchanged', () async {
    final plain = await item(await log());
    final id = await log(card: cardId);
    final e = await item(id);
    expect(e.debitCardId, cardId);
    expect(plain.debitCardId, isNull);
    expect(e.legs.single.accountId, bankId);
    expect(e.legs.single.amount, Money(-5000, 'EGP'));
  });

  test('a card of another Account is refused', () async {
    expect(log(card: otherCardId), throwsArgumentError);
  });

  test('edit sets, changes and clears the card', () async {
    final repo = c.read(entriesRepositoryProvider);
    final id = await log();
    await repo.update(id, debitCard: Value(cardId));
    expect((await item(id)).debitCardId, cardId);
    await repo.update(id, title: 'Dinner');
    expect((await item(id)).debitCardId, cardId, reason: 'left alone');
    await repo.update(id, debitCard: const Value(null));
    expect((await item(id)).debitCardId, isNull);
  });

  test('moving the Entry to another Account clears the card', () async {
    final repo = c.read(entriesRepositoryProvider);
    final id = await log(card: cardId);
    await repo.update(id, accountId: otherBankId);
    expect((await item(id)).debitCardId, isNull);
    await repo.update(id, accountId: bankId, debitCard: Value(cardId));
    expect((await item(id)).debitCardId, cardId);
  });

  test('only an Expense takes a card', () async {
    final repo = c.read(entriesRepositoryProvider);
    final income = await repo.logIncome(
      title: 'Pay',
      accountId: bankId,
      amount: Money(100, 'EGP'),
      paidDate: CalendarDay(2026, 12, 12),
    );
    expect(repo.update(income, debitCard: Value(cardId)), throwsArgumentError);
  });

  test('Duplicate keeps the card', () async {
    final id = await log(card: cardId);
    final copy = await c.read(entriesRepositoryProvider).duplicate(id);
    expect((await item(copy)).debitCardId, cardId);
  });

  test('a deleted card leaves its Entry readable', () async {
    final id = await log(card: cardId);
    await c.read(accountsRepositoryProvider).deleteDebitCard(cardId);
    final e = await item(id);
    expect(e.title, 'Lunch');
    expect(e.legs.single.accountId, bankId);
  });
}
