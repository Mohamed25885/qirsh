import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/database.dart';
import 'package:qirsh/data/entries_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/data/tables.dart';
import 'package:qirsh/domain/account.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/rate.dart';
import 'package:qirsh/features/entries/entries_providers.dart';

import '../helpers.dart';

Money egp(int minor) => Money(minor, 'EGP');
final today = CalendarDay(2026, 12, 12);

void main() {
  late ProviderContainer c;
  late AccountsRepository accounts;

  setUp(() async {
    c = makeContainer(clock: FakeClock()..now = DateTime(2026, 12, 12, 9));
    await c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP');
    accounts = c.read(accountsRepositoryProvider);
  });

  Future<List<Account>> wallets(String currency) async => [
    for (final b in await latest(c, balancesProvider.future))
      if (b.account.type == AccountType.cashWallet &&
          b.account.currency == currency)
        b.account,
  ];

  Future<Money> balanceOf(String id) async => (await latest(
    c,
    balancesProvider.future,
  )).firstWhere((b) => b.account.id == id).balance;

  test('onboarding creates the stable-id default Cash Wallet', () async {
    final wallet = await accounts.cashWallet('EGP');
    expect(wallet.id, AccountsRepository.cashWalletId('EGP'));
    expect(wallet.isDefault, isTrue);
    expect(wallet.name, isNull);
  });

  test('a second wallet in a currency needs a title and is not the default', () async {
    expect(
      () => accounts.createCashWallet(currency: 'EGP'),
      throwsArgumentError,
    );
    final travel = await accounts.createCashWallet(
      currency: 'EGP',
      title: '  Travel cash  ',
    );
    final all = await wallets('EGP');
    expect(all, hasLength(2));
    expect(all.firstWhere((w) => w.id == travel).name, 'Travel cash');
    expect(
      all.where((w) => w.isDefault).single.id,
      AccountsRepository.cashWalletId('EGP'),
    );
  });

  test('editing titles and moving the default', () async {
    final stable = AccountsRepository.cashWalletId('EGP');
    final travel = await accounts.createCashWallet(
      currency: 'EGP',
      title: 'Travel cash',
    );
    // The first, untitled wallet still exists, so Travel cash can't lose its
    // title.
    expect(
      () => accounts.updateCashWallet(travel, title: ' '),
      throwsArgumentError,
    );
    await accounts.updateCashWallet(stable, title: 'Everyday');
    // Now no other untitled wallet is left.
    await accounts.updateCashWallet(travel, title: '');
    expect(
      (await wallets('EGP')).firstWhere((w) => w.id == travel).name,
      isNull,
    );
    await accounts.updateCashWallet(
      travel,
      title: 'Travel cash',
      makeDefault: true,
    );
    final all = await wallets('EGP');
    expect(all.where((w) => w.isDefault).single.id, travel);
    // The old default can now be made the default again.
    await accounts.updateCashWallet(stable, title: 'Everyday', makeDefault: true);
    expect(
      (await wallets('EGP')).where((w) => w.isDefault).single.id,
      stable,
    );
  });

  test('pendingCashWallet is the default wallet, or a pending stable-id one',
      () async {
    final travel = await accounts.createCashWallet(
      currency: 'EGP',
      title: 'Travel cash',
      makeDefault: true,
    );
    expect((await accounts.pendingCashWallet('EGP')).id, travel);
    final usd = await accounts.pendingCashWallet('USD');
    expect(usd.id, AccountsRepository.cashWalletId('USD'));
    expect(usd.isDefault, isTrue);
    expect(usd.name, isNull);
  });

  test('deleting the default promotes another; an empty currency revives the '
      'stable id on the next use', () async {
    final stable = AccountsRepository.cashWalletId('EGP');
    final travel = await accounts.createCashWallet(
      currency: 'EGP',
      title: 'Travel cash',
    );
    await accounts.deleteCashWallet(stable);
    var all = await wallets('EGP');
    expect(all.single.id, travel);
    expect(all.single.isDefault, isTrue);
    await accounts.deleteCashWallet(travel);
    expect(await wallets('EGP'), isEmpty);
    await accounts.ensureCashWallet('EGP');
    all = await wallets('EGP');
    expect(all.single.id, stable);
    expect(all.single.isDefault, isTrue);
    expect(all.single.name, isNull);
  });

  test('deleting a wallet that holds money is refused', () async {
    final stable = AccountsRepository.cashWalletId('EGP');
    await c
        .read(entriesRepositoryProvider)
        .logIncome(title: 'Cash', accountId: stable, amount: egp(1000), paidDate: today);
    expect(
      () => accounts.deleteCashWallet(stable),
      throwsA(isA<AccountNotSettledException>()),
    );
  });

  test('carry in the same currency is a Transfer, and stays one transaction',
      () async {
    final entries = c.read(entriesRepositoryProvider);
    final travel = await accounts.createCashWallet(
      currency: 'EGP',
      title: 'Travel cash',
    );
    final cib = await accounts.createBankAccount(name: 'CIB', currency: 'EGP');
    await entries.logIncome(
      title: 'Cash',
      accountId: travel,
      amount: egp(120000),
      paidDate: today,
    );
    await entries.moveWalletAndDelete(
      title: 'Transfer',
      walletId: travel,
      toAccountId: cib,
      paidDate: today,
    );
    expect(await balanceOf(cib), egp(120000));
    expect((await wallets('EGP')).any((w) => w.id == travel), isFalse);
    final rows = await latest(c, entryItemsProvider.future);
    expect(rows.where((e) => e.type == EntryType.transfer), hasLength(1));
    // The wallet's own Entry stays in history.
    expect(rows.where((e) => e.title == 'Cash'), hasLength(1));
  });

  test('carry in another currency is an Exchange, with an optional fee taken '
      'from the wallet first', () async {
    final entries = c.read(entriesRepositoryProvider);
    final stable = AccountsRepository.cashWalletId('EGP');
    final usd = await accounts.createCashWallet(currency: 'USD');
    await entries.logIncome(
      title: 'Cash',
      accountId: stable,
      amount: egp(120000),
      paidDate: today,
    );
    await entries.moveWalletAndDelete(
      title: 'Exchange',
      feeTitle: 'Fee',
      walletId: stable,
      toAccountId: usd,
      paidDate: today,
      rate: Rate.tryParse('49.30'),
      fee: egp(1500),
    );
    expect(await balanceOf(usd), Money(2404, 'USD'));
    expect(await wallets('EGP'), isEmpty);
    final rows = await latest(c, entryItemsProvider.future);
    expect(rows.where((e) => e.type == EntryType.exchange), hasLength(1));
    expect(
      rows.where(
        (e) =>
            e.type == EntryType.expense &&
            e.categoryId == stableId('category/fees'),
      ),
      hasLength(1),
    );
  });

  group('changing an Entry of a deleted wallet keeps the totals right', () {
    late EntriesRepository entries;
    late String travel, cib, income, carry;

    setUp(() async {
      entries = c.read(entriesRepositoryProvider);
      travel = await accounts.createCashWallet(
        currency: 'EGP',
        title: 'Travel cash',
      );
      cib = await accounts.createBankAccount(name: 'CIB', currency: 'EGP');
      income = await entries.logIncome(
        title: 'Cash',
        accountId: travel,
        amount: egp(120000),
        paidDate: today,
      );
      await entries.moveWalletAndDelete(
        title: 'Transfer',
        walletId: travel,
        toAccountId: cib,
        paidDate: today,
      );
      carry = (await latest(
        c,
        entryItemsProvider.future,
      )).singleWhere((e) => e.type == EntryType.transfer).id;
    });

    Future<Map<String, int>> balances() async => {
      for (final b in await latest(c, balancesProvider.future))
        b.account.id: b.balance.minorUnits,
    };
    final stable = AccountsRepository.cashWalletId('EGP');

    test('deleting its closing Transfer', () async {
      await entries.delete(carry);
      expect(await balances(), {stable: 0, travel: 120000, cib: 0});
    });

    test('lowering its closing Transfer', () async {
      await entries.update(carry, amount: egp(50000));
      expect(await balances(), {stable: 0, travel: 70000, cib: 50000});
    });

    test('restoring its closing Transfer', () async {
      await entries.delete(carry);
      expect(await entries.restore(carry), isTrue);
      final after = await balances();
      expect(after, {stable: 0, travel: 0, cib: 120000});
    });

    test('restoring it when an older version left the wallet deleted', () async {
      await entries.delete(carry);
      await c
          .read(databaseProvider)
          .customStatement('UPDATE accounts SET deleted = 1 WHERE id = ?', [
            travel,
          ]);
      expect(await entries.restore(carry), isTrue);
      expect(await balances(), {stable: 0, travel: 0, cib: 120000});
    });

    test('an edit that moves no money leaves the wallet deleted', () async {
      await entries.update(carry, title: 'Moved to CIB');
      expect(await balances(), {stable: 0, cib: 120000});
    });

    test('a Bank Account comes back too', () async {
      final nbe = await accounts.createBankAccount(name: 'NBE', currency: 'EGP');
      final moved = await entries.logTransfer(
        title: 'Transfer',
        fromAccountId: cib,
        toAccountId: nbe,
        amount: egp(120000),
        paidDate: today,
      );
      await accounts.delete(cib);
      await entries.delete(moved);
      expect(await balances(), {stable: 0, cib: 120000, nbe: 0});
    });

    test('duplicating an old Entry of the first wallet', () async {
      final old = await entries.logIncome(
        title: 'Cash',
        accountId: stable,
        amount: egp(1000),
        paidDate: today,
      );
      await entries.moveWalletAndDelete(
        title: 'Transfer',
        walletId: stable,
        toAccountId: cib,
        paidDate: today,
      );
      await accounts.createCashWallet(currency: 'EGP', title: 'Home');
      await entries.duplicate(old);
      final after = await balances();
      expect(after.values.fold(0, (a, b) => a + b), 122000);
      expect(after[stable], 1000);
    });

    test('the wallet is the default again only when no other is left', () async {
      await entries.delete(carry);
      expect(
        (await wallets('EGP')).where((w) => w.isDefault).single.id,
        stable,
      );
      await entries.restore(carry);
      await accounts.deleteCashWallet(travel);
      await accounts.deleteCashWallet(stable);
      await entries.delete(carry);
      final only = (await wallets('EGP')).single;
      expect(only.id, travel);
      expect(only.isDefault, isTrue);
    });

    test('deleting an old Entry of its own', () async {
      await entries.delete(income);
      expect(await balances(), {stable: 0, travel: -120000, cib: 120000});
    });
  });

  test('Rate.inverse converts the other way', () {
    final rate = Rate.tryParse('49.30')!;
    expect(
      rate.inverse().convert(Money(120000, 'EGP'), 'USD'),
      Money(2434, 'USD'),
    );
  });
}
