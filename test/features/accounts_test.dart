import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/account.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/features/accounts/accounts_providers.dart';
import 'package:qirsh/features/entries/entries_providers.dart';

import '../helpers.dart';

void main() {
  late ProviderContainer c;
  late AccountsRepository accounts;
  late String foodId;

  setUp(() async {
    c = makeContainer();
    await c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP');
    accounts = c.read(accountsRepositoryProvider);
    foodId = (await latest(c, categoriesProvider.future)).first.id;
  });

  Future<Money> balanceOf(String id) async => (await latest(
    c,
    balancesProvider.future,
  )).firstWhere((b) => b.account.id == id).balance;

  Future<void> spend(String accountId, int minor) => c
      .read(entriesRepositoryProvider)
      .logExpense(
        title: 'Test',
        accountId: accountId,
        amount: Money(minor, 'EGP'),
        categoryId: foodId,
        paidDate: CalendarDay(2026, 12, 12),
      );

  group('Bank Account', () {
    test('the opening balance counts toward the balance', () async {
      final id = await accounts.createBankAccount(
        name: 'CIB',
        currency: 'EGP',
        openingBalance: Money(500000, 'EGP'),
      );
      expect(await balanceOf(id), Money(500000, 'EGP'));
      await spend(id, 12000);
      expect(await balanceOf(id), Money(488000, 'EGP'));
    });

    test('the opening balance is optional', () async {
      final id = await accounts.createBankAccount(name: 'CIB', currency: 'EGP');
      expect(await balanceOf(id), Money(0, 'EGP'));
    });

    test('entryCount counts the confirmed Entries that touch it', () async {
      final id = await accounts.createBankAccount(name: 'CIB', currency: 'EGP');
      expect(await accounts.entryCount(id), 0);
      await spend(id, 100);
      await spend(id, 200);
      expect(await accounts.entryCount(id), 2);
    });

    test('a balance below zero is allowed', () async {
      final id = await accounts.createBankAccount(name: 'CIB', currency: 'EGP');
      await spend(id, 5000);
      expect(await balanceOf(id), Money(-5000, 'EGP'));
    });

    test('can be edited', () async {
      final id = await accounts.createBankAccount(
        name: 'CIB',
        currency: 'EGP',
        openingBalance: Money(100, 'EGP'),
      );
      await accounts.updateBankAccount(
        id,
        name: 'NBE',
        openingBalance: Money(900, 'EGP'),
      );
      final row = (await latest(
        c,
        balancesProvider.future,
      )).firstWhere((b) => b.account.id == id);
      expect(row.account.name, 'NBE');
      expect(row.balance, Money(900, 'EGP'));
    });

    test('needs a name, and an opening balance in its currency', () {
      expect(
        () => accounts.createBankAccount(name: ' ', currency: 'EGP'),
        throwsArgumentError,
      );
      expect(
        () => accounts.createBankAccount(
          name: 'CIB',
          currency: 'EGP',
          openingBalance: Money(1, 'USD'),
        ),
        throwsArgumentError,
      );
    });

    test(
      'deleting leaves a Delete Marker and hides it from balances',
      () async {
        final db = c.read(databaseProvider);
        final id = await accounts.createBankAccount(
          name: 'CIB',
          currency: 'EGP',
        );
        final before = (await db.select(db.accounts).get()).firstWhere(
          (a) => a.id == id,
        );
        await accounts.delete(id);
        final after = (await db.select(db.accounts).get()).firstWhere(
          (a) => a.id == id,
        );
        expect(after.deleted, isTrue);
        expect(after.hlc.compareTo(before.hlc), greaterThan(0));
        final listed = await latest(c, balancesProvider.future);
        expect(listed.where((b) => b.account.id == id), isEmpty);
      },
    );

    test('is not deleted while its balance is not exactly zero', () async {
      final owing = await accounts.createBankAccount(
        name: 'Overdrawn',
        currency: 'EGP',
      );
      await spend(owing, 100);
      final holding = await accounts.createBankAccount(
        name: 'Holding',
        currency: 'EGP',
        openingBalance: Money(500, 'EGP'),
      );
      for (final id in [owing, holding]) {
        await expectLater(
          accounts.delete(id),
          throwsA(isA<AccountNotSettledException>()),
        );
      }
      expect(await balanceOf(owing), Money(-100, 'EGP'));
      expect(await balanceOf(holding), Money(500, 'EGP'));
    });

    test('an Expense cannot be paid from a deleted Account', () async {
      final id = await accounts.createBankAccount(name: 'CIB', currency: 'EGP');
      await accounts.delete(id);
      expect(() => spend(id, 100), throwsArgumentError);
    });
  });

  group('Debit Card', () {
    late String bankId;
    setUp(
      () async => bankId = await accounts.createBankAccount(
        name: 'CIB',
        currency: 'EGP',
      ),
    );

    test('is a name and 4 digits, and is not an Account', () async {
      await accounts.addDebitCard(bankId, name: 'Visa Debit', last4: '4242');
      final cards = await latest(c, debitCardsProvider.future);
      expect(cards.single.name, 'Visa Debit');
      expect(cards.single.last4, '4242');
      expect(cards.single.bankAccountId, bankId);
      expect((await latest(c, balancesProvider.future)), hasLength(2));
    });

    test('can be edited and deleted as a marker', () async {
      final id = await accounts.addDebitCard(bankId, name: 'A', last4: '1111');
      await accounts.updateDebitCard(id, name: 'B', last4: '2222');
      expect((await latest(c, debitCardsProvider.future)).single.last4, '2222');
      await accounts.deleteDebitCard(id);
      expect(await latest(c, debitCardsProvider.future), isEmpty);
      final db = c.read(databaseProvider);
      expect((await db.select(db.debitCards).get()).single.deleted, isTrue);
    });

    test('a missing or deleted card cannot be edited or deleted', () async {
      final id = await accounts.addDebitCard(bankId, name: 'A', last4: '1111');
      await accounts.deleteDebitCard(id);
      expect(
        () => accounts.updateDebitCard(id, name: 'B', last4: '2222'),
        throwsArgumentError,
      );
      expect(() => accounts.deleteDebitCard(id), throwsArgumentError);
      expect(() => accounts.deleteDebitCard('nope'), throwsArgumentError);
      expect(
        () => accounts.updateDebitCard('nope', name: 'B', last4: '2222'),
        throwsArgumentError,
      );
    });

    test('debitCardsFor lists only that Bank Account\'s cards', () async {
      final other = await accounts.createBankAccount(
        name: 'NBE',
        currency: 'EGP',
      );
      await accounts.addDebitCard(bankId, name: 'A', last4: '1111');
      await accounts.addDebitCard(other, name: 'B', last4: '2222');
      await latest(c, debitCardsProvider.future);
      expect(c.read(debitCardsFor(bankId)).single.name, 'A');
      expect(c.read(debitCardsFor(other)).single.name, 'B');
    });

    test('must have a name and exactly 4 digits', () {
      for (final bad in ['123', '12345', 'abcd', '12 4']) {
        expect(
          () => accounts.addDebitCard(bankId, name: 'A', last4: bad),
          throwsArgumentError,
        );
      }
      expect(
        () => accounts.addDebitCard(bankId, name: '', last4: '1234'),
        throwsArgumentError,
      );
    });

    test('attaches only to a live Bank Account', () async {
      final card = await accounts.createCreditCard(
        name: 'Card',
        terms: CreditCardTerms(
          limit: Money(100000, 'EGP'),
          statementDay: 1,
          dueDay: 20,
        ),
      );
      expect(
        () => accounts.addDebitCard(card, name: 'A', last4: '1234'),
        throwsArgumentError,
      );
      await accounts.delete(bankId);
      expect(
        () => accounts.addDebitCard(bankId, name: 'A', last4: '1234'),
        throwsArgumentError,
      );
    });

    test('deleting its Bank Account deletes its cards', () async {
      await accounts.addDebitCard(bankId, name: 'A', last4: '1234');
      await accounts.delete(bankId);
      expect(await latest(c, debitCardsProvider.future), isEmpty);
    });
  });

  group('Bank Account saved with its Debit Cards', () {
    Future<(int, int)> counts() async {
      final db = c.read(databaseProvider);
      return (
        (await db.select(db.accounts).get())
            .where((a) => a.name == 'CIB')
            .length,
        (await db.select(db.debitCards).get()).length,
      );
    }

    test('saves the account and every card together', () async {
      final id = await accounts.createBankAccountWithCards(
        name: 'CIB',
        currency: 'EGP',
        cards: [(name: 'A', last4: '1111'), (name: 'B', last4: '2222')],
      );
      final cards = await latest(c, debitCardsProvider.future);
      expect(cards.map((d) => d.bankAccountId).toSet(), {id});
      expect(cards.map((d) => d.last4), unorderedEquals(['1111', '2222']));
    });

    test('a bad card saves nothing, and a retry makes one account', () async {
      final bad = [(name: 'A', last4: '1111'), (name: 'B', last4: '22')];
      await expectLater(
        accounts.createBankAccountWithCards(
          name: 'CIB',
          currency: 'EGP',
          cards: bad,
        ),
        throwsArgumentError,
      );
      expect(await counts(), (0, 0));
      await accounts.createBankAccountWithCards(
        name: 'CIB',
        currency: 'EGP',
        cards: [bad.first, (name: 'B', last4: '2222')],
      );
      expect(await counts(), (1, 2));
    });
  });

  group('Credit Card', () {
    Future<String> card() => accounts.createCreditCard(
      name: 'Platinum',
      terms: CreditCardTerms(
        limit: Money(5000000, 'EGP'),
        statementDay: 25,
        dueDay: 12,
      ),
    );

    test('it can start by owing: the owed amount is the opening balance, '
        'below zero, and it keeps its last 4 digits', () async {
      final id = await accounts.createCreditCard(
        name: 'Visa',
        terms: CreditCardTerms(
          limit: Money(5000000, 'EGP'),
          statementDay: 5,
          dueDay: 20,
          last4: '4521',
          owed: Money(150000, 'EGP'),
        ),
      );
      expect(await balanceOf(id), Money(-150000, 'EGP'));
      var row = (await latest(
        c,
        balancesProvider.future,
      )).firstWhere((b) => b.account.id == id).account;
      expect(row.last4, '4521');
      // Editing sets both again; no owed amount means it owes nothing.
      await accounts.updateCreditCard(
        id,
        name: 'Visa',
        terms: CreditCardTerms(
          limit: Money(5000000, 'EGP'),
          statementDay: 5,
          dueDay: 20,
        ),
      );
      expect(await balanceOf(id), Money(0, 'EGP'));
      row = (await latest(
        c,
        balancesProvider.future,
      )).firstWhere((b) => b.account.id == id).account;
      expect(row.last4, isNull);
    });

    test('last 4 must be 4 digits and owed must be in the card currency', () {
      expect(
        () => accounts.createCreditCard(
          name: 'V',
          terms: CreditCardTerms(
            limit: Money(100, 'EGP'),
            statementDay: 5,
            dueDay: 20,
            last4: '12',
          ),
        ),
        throwsArgumentError,
      );
      expect(
        () => accounts.createCreditCard(
          name: 'V',
          terms: CreditCardTerms(
            limit: Money(100, 'EGP'),
            statementDay: 5,
            dueDay: 20,
            owed: Money(100, 'USD'),
          ),
        ),
        throwsArgumentError,
      );
    });

    test('starts owing nothing; paying with it raises what it owes', () async {
      final id = await card();
      expect(await balanceOf(id), Money(0, 'EGP'));
      await spend(id, 20000);
      // What is owed is the balance, below zero (ADR 0015).
      expect(await balanceOf(id), Money(-20000, 'EGP'));
      await spend(id, 5000);
      expect(await balanceOf(id), Money(-25000, 'EGP'));
    });

    test(
      'keeps its limit, Statement Day and Due Day, and can be edited',
      () async {
        final id = await card();
        await accounts.updateCreditCard(
          id,
          name: 'Gold',
          terms: CreditCardTerms(
            limit: Money(100, 'EGP'),
            statementDay: 1,
            dueDay: 28,
          ),
        );
        final a = (await latest(
          c,
          balancesProvider.future,
        )).firstWhere((b) => b.account.id == id).account;
        expect(
          (a.type, a.name, a.creditLimit, a.statementDay, a.dueDay),
          (AccountType.creditCard, 'Gold', 100, 1, 28),
        );
      },
    );

    test('needs a limit above zero and days from 1 to 31', () {
      Future<String> make({int limit = 100, int s = 1, int d = 1}) =>
          accounts.createCreditCard(
            name: 'X',
            terms: CreditCardTerms(
              limit: Money(limit, 'EGP'),
              statementDay: s,
              dueDay: d,
            ),
          );
      expect(() => make(limit: 0), throwsArgumentError);
      expect(() => make(s: 0), throwsArgumentError);
      expect(() => make(d: 32), throwsArgumentError);
    });

    test('is not deleted while it owes', () async {
      final id = await card();
      await spend(id, 100);
      await expectLater(
        accounts.delete(id),
        throwsA(isA<AccountNotSettledException>()),
      );
    });

    test('can be deleted as a marker', () async {
      final id = await card();
      await accounts.delete(id);
      expect(
        (await latest(
          c,
          balancesProvider.future,
        )).where((b) => b.account.id == id),
        isEmpty,
      );
    });
  });

  test('saveBankAccount and saveCreditCard create, then edit', () async {
    await accounts.saveBankAccount(null, name: 'CIB', currency: 'EGP');
    final bank = (await latest(
      c,
      balancesProvider.future,
    )).firstWhere((b) => b.account.name == 'CIB').account;
    await accounts.saveBankAccount(
      bank.id,
      name: 'NBE',
      currency: 'EGP',
      openingBalance: Money(-100, 'EGP'),
    );
    await accounts.saveCreditCard(
      null,
      name: 'Gold',
      terms: CreditCardTerms(
        limit: Money(1000, 'EGP'),
        statementDay: 1,
        dueDay: 2,
      ),
    );
    final rows = await latest(c, balancesProvider.future);
    expect(rows.firstWhere((b) => b.account.id == bank.id).account.name, 'NBE');
    expect(
      rows.firstWhere((b) => b.account.id == bank.id).balance.minorUnits,
      -100,
    );
    expect(rows.where((b) => b.account.name == 'Gold'), hasLength(1));
  });

  test('the Cash Wallet cannot be edited or deleted here', () async {
    final wallet = AccountsRepository.cashWalletId('EGP');
    expect(() => accounts.delete(wallet), throwsArgumentError);
    expect(
      () => accounts.updateBankAccount(wallet, name: 'x'),
      throwsArgumentError,
    );
  });
}
