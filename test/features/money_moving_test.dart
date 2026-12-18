import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/entries_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry.dart';
import 'package:qirsh/domain/ledger.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/features/entries/entries_providers.dart';

import '../helpers.dart';

Money egp(int minor) => Money(minor, 'EGP');

void main() {
  late ProviderContainer c;
  late String wallet, bank, card, foodId, shoppingId;
  final day = CalendarDay(2026, 12, 12);

  setUp(() async {
    c = makeContainer();
    await c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP');
    final accounts = c.read(accountsRepositoryProvider);
    bank = await accounts.createBankAccount(name: 'CIB', currency: 'EGP');
    card = await accounts.createCreditCard(
      name: 'Visa',
      terms: CreditCardTerms(limit: egp(5000000), statementDay: 1, dueDay: 20),
    );
    wallet = (await latest(
      c,
      balancesProvider.future,
    )).firstWhere((b) => b.account.name == null).account.id;
    final categories = await latest(c, categoriesProvider.future);
    foodId = categories.first.id;
    shoppingId = categories.firstWhere((x) => x.builtIn == 'shopping').id;
  });

  EntriesRepository repo() => c.read(entriesRepositoryProvider);

  Future<Money> balanceOf(String id) async => (await latest(
    c,
    balancesProvider.future,
  )).firstWhere((b) => b.account.id == id).balance;

  Future<CashFlow> flow() async =>
      (await latest<CashFlow?>(c, thisMonthCashFlowProvider.future))!;

  test('Income raises an Account and is money in', () async {
    await repo().logIncome(
      title: 'Test',
      accountId: bank,
      amount: egp(2500000),
      paidDate: day,
    );
    expect(await balanceOf(bank), egp(2500000));
    expect((await flow()).moneyIn, egp(2500000));
  });

  test('a Transfer moves money and is neither spending nor Income', () async {
    await repo().logIncome(
      title: 'Test',
      accountId: bank,
      amount: egp(100000),
      paidDate: day,
    );
    await repo().logTransfer(
      title: 'Test',
      fromAccountId: bank,
      toAccountId: wallet,
      amount: egp(40000),
      paidDate: day,
    );
    expect(await balanceOf(bank), egp(60000));
    expect(await balanceOf(wallet), egp(40000));
    final f = await flow();
    expect(f.moneyIn, egp(100000));
    expect(f.moneyOut, egp(0));
    expect(f.externalIn, egp(0));
  });

  test('a Transfer from External is an External inflow, not Income', () async {
    await repo().logTransfer(
      title: 'Test',
      fromAccountId: null,
      toAccountId: wallet,
      amount: egp(5000),
      paidDate: day,
    );
    expect(await balanceOf(wallet), egp(5000));
    final f = await flow();
    expect(f.externalIn, egp(5000));
    expect(f.moneyIn, egp(0));
  });

  test('a Transfer to External lowers the Account, not money out', () async {
    await repo().logTransfer(
      title: 'Test',
      fromAccountId: wallet,
      toAccountId: null,
      amount: egp(5000),
      paidDate: day,
    );
    expect(await balanceOf(wallet), egp(-5000));
    expect((await flow()).moneyOut, egp(0));
  });

  test('a Refund linked to an Expense reduces money out, not Income', () async {
    final expense = await repo().logExpense(
      title: 'Test',
      accountId: wallet,
      amount: egp(3000),
      categoryId: shoppingId,
      paidDate: day,
    );
    await repo().logRefund(
      title: 'Test',
      accountId: wallet,
      amount: egp(1000),
      paidDate: day,
      refundOfEntryId: expense,
    );
    expect(await balanceOf(wallet), egp(-2000));
    final f = await flow();
    expect(f.moneyOut, egp(2000));
    expect(f.moneyIn, egp(0));
    // It takes the Expense's Category, so it reduces that Category's spending.
    final db = c.read(databaseProvider);
    final refund = await (db.select(
      db.entries,
    )..where((e) => e.type.equalsValue(EntryType.refund))).getSingle();
    expect(refund.categoryId, shoppingId);
    expect(refund.refundOfEntryId, expense);
  });

  test('a Refund without an Expense takes the chosen Category', () async {
    await repo().logRefund(
      title: 'Test',
      accountId: wallet,
      amount: egp(700),
      paidDate: day,
      categoryId: foodId,
    );
    final db = c.read(databaseProvider);
    final refund = await db.select(db.entries).getSingle();
    expect(refund.categoryId, foodId);
    expect(refund.refundOfEntryId, isNull);
    expect((await flow()).moneyOut, egp(-700));
  });

  test('a Refund needs an Expense or a Category, and an Expense', () async {
    await expectLater(
      repo().logRefund(
        title: 'Test',
        accountId: wallet,
        amount: egp(1),
        paidDate: day,
      ),
      throwsArgumentError,
    );
    final income = await repo().logIncome(
      title: 'Test',
      accountId: wallet,
      amount: egp(1),
      paidDate: day,
    );
    await expectLater(
      repo().logRefund(
        title: 'Test',
        accountId: wallet,
        amount: egp(1),
        paidDate: day,
        refundOfEntryId: income,
      ),
      throwsArgumentError,
    );
  });

  test(
    'a partial Card Payment from a Bank Account lowers what is owed',
    () async {
      await repo().logExpense(
        title: 'Test',
        accountId: card,
        amount: egp(300000),
        categoryId: foodId,
        paidDate: day,
      );
      expect(await balanceOf(card), egp(-300000));
      await repo().logCardPayment(
        title: 'Test',
        cardId: card,
        fromAccountId: bank,
        amount: egp(100000),
        paidDate: day,
      );
      expect(await balanceOf(card), egp(-200000));
      expect(await balanceOf(bank), egp(-100000));
    },
  );

  test('an early Card Payment from External reduces what the card owes and '
      'is not Income', () async {
    await repo().logExpense(
      title: 'Test',
      accountId: card,
      amount: egp(300000),
      categoryId: foodId,
      paidDate: day,
    );
    await repo().logCardPayment(
      title: 'Test',
      cardId: card,
      fromAccountId: null,
      amount: egp(50000),
      paidDate: day,
    );
    expect(await balanceOf(card), egp(-250000));
    final f = await flow();
    expect(f.externalIn, egp(50000));
    expect(f.moneyIn, egp(0));
    expect(f.moneyOut, egp(300000));
  });

  test('a Card Payment must go to a Credit Card', () async {
    await expectLater(
      repo().logCardPayment(
        title: 'Test',
        cardId: bank,
        fromAccountId: wallet,
        amount: egp(1),
        paidDate: day,
      ),
      throwsArgumentError,
    );
  });

  test('a Transfer needs both Accounts in one currency', () async {
    await c.read(accountsRepositoryProvider).ensureCashWallet('USD');
    final usd = AccountsRepository.cashWalletId('USD');
    await expectLater(
      repo().logTransfer(
        title: 'Test',
        fromAccountId: wallet,
        toAccountId: usd,
        amount: egp(100),
        paidDate: day,
      ),
      throwsArgumentError,
    );
    expect(await balanceOf(wallet), egp(0));
  });

  test('a Transfer to a Credit Card is stored as a Card Payment', () async {
    await repo().logTransfer(
      title: 'Test',
      fromAccountId: wallet,
      toAccountId: card,
      amount: egp(100),
      paidDate: day,
    );
    final db = c.read(databaseProvider);
    expect(
      (await db.select(db.entries).getSingle()).type,
      EntryType.cardPayment,
    );
  });

  test('deleting a Transfer restores both balances', () async {
    final id = await repo().logTransfer(
      title: 'Test',
      fromAccountId: bank,
      toAccountId: wallet,
      amount: egp(100),
      paidDate: day,
    );
    await repo().delete(id);
    expect(await balanceOf(bank), egp(0));
    expect(await balanceOf(wallet), egp(0));
  });

  test('recent Expenses list only live Expenses, newest first', () async {
    final a = await repo().logExpense(
      title: 'Test',
      accountId: wallet,
      amount: egp(100),
      categoryId: foodId,
      paidDate: CalendarDay(2026, 12, 10),
    );
    final b = await repo().logExpense(
      title: 'Test',
      accountId: wallet,
      amount: egp(200),
      categoryId: foodId,
      paidDate: CalendarDay(2026, 12, 11),
    );
    final gone = await repo().logExpense(
      title: 'Test',
      accountId: wallet,
      amount: egp(300),
      categoryId: foodId,
      paidDate: day,
    );
    await repo().delete(gone);
    await repo().logIncome(
      title: 'Test',
      accountId: wallet,
      amount: egp(1),
      paidDate: day,
    );
    final recent = await latest(c, recentExpensesProvider('EGP').future);
    expect([for (final r in recent) r.id], [b, a]);
  });

  test('Home figures cover this month only, Paid Date deciding', () async {
    await repo().logIncome(
      title: 'Test',
      accountId: bank,
      amount: egp(900),
      paidDate: CalendarDay(2026, 11, 30),
    );
    await repo().logIncome(
      title: 'Test',
      accountId: bank,
      amount: egp(100),
      paidDate: CalendarDay(2026, 12, 1),
    );
    expect((await flow()).moneyIn, egp(100));
  });
}
