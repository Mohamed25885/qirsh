import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/entries_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/data/rate_source.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry_item.dart';
import 'package:qirsh/domain/ledger.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/rate.dart';
import 'package:qirsh/features/entries/entries_providers.dart';
import 'package:qirsh/features/inbox/inbox_providers.dart';

import '../helpers.dart';

Money egp(int minor) => Money(minor, 'EGP');

void main() {
  late ProviderContainer c;
  late FakeRateSource source;
  late String wallet, food;
  final day = CalendarDay(2026, 12, 12);

  setUp(() async {
    source = FakeRateSource();
    c = makeContainer(rates: source);
    await c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP');
    wallet = AccountsRepository.cashWalletId('EGP');
    food = (await latest(c, categoriesProvider.future)).first.id;
  });

  EntriesRepository repo() => c.read(entriesRepositoryProvider);
  Future<List<EntryItem>> pending() => latest(c, pendingEntriesProvider.future);
  Future<List<EntryItem>> items() => latest(c, entryItemsProvider.future);
  Future<Money> balance() async => (await latest(
    c,
    balancesProvider.future,
  )).firstWhere((b) => b.account.id == wallet).balance;
  Future<CashFlow> flow() async =>
      (await latest<CashFlow?>(c, thisMonthCashFlowProvider.future))!;
  Future<String> logPending(Money amount) => repo().logPendingExpense(
    title: 'Test',
    accountId: AccountsRepository.cashWalletId(amount.currency),
    amount: amount,
    categoryId: food,
    paidDate: day,
  );

  test('a Pending Entry changes no balance, total or list', () async {
    await repo().logExpense(
      title: 'Test',
      accountId: wallet,
      amount: egp(1000),
      categoryId: food,
      paidDate: day,
    );
    await logPending(egp(5000));
    expect(await balance(), egp(-1000));
    final f = await flow();
    expect(f.moneyOut, egp(1000));
    expect((await items()).length, 1);
    expect(await latest(c, recentExpensesProvider('EGP').future), hasLength(1));
    // It is in the Inbox, as the amount it would be.
    expect((await pending()).single.amount, egp(5000));
    expect(await latest(c, pendingCountProvider.future), 1);
  });

  test('confirming makes it count, and it leaves the Inbox', () async {
    final id = await logPending(egp(5000));
    await repo().confirm(id);
    expect(await balance(), egp(-5000));
    expect((await flow()).moneyOut, egp(5000));
    expect((await items()).single.id, id);
    expect(await pending(), isEmpty);
    expect(await latest(c, pendingCountProvider.future), 0);
  });

  test('discarding removes it and nothing ever counted', () async {
    final id = await logPending(egp(5000));
    await repo().discard(id);
    expect(await pending(), isEmpty);
    expect(await balance(), egp(0));
    expect(await items(), isEmpty);
  });

  test('only a Pending Entry can be confirmed or discarded', () async {
    final id = await repo().logExpense(
      title: 'Test',
      accountId: wallet,
      amount: egp(1000),
      categoryId: food,
      paidDate: day,
    );
    expect(() => repo().confirm(id), throwsArgumentError);
    expect(() => repo().discard(id), throwsArgumentError);
    expect(() => repo().confirm('nope'), throwsArgumentError);
    expect(await items(), hasLength(1));
  });

  test('a Pending Entry can be edited before it is confirmed', () async {
    final id = await logPending(egp(5000));
    await repo().update(id, amount: egp(7000));
    expect((await pending()).single.amount, egp(7000));
    await repo().confirm(id);
    expect(await balance(), egp(-7000));
  });

  test('a foreign Pending Entry with no rate waits for one', () async {
    final id = await logPending(Money(2000, 'USD'));
    expect((await pending()).single.dayRate, isNull);
    await expectLater(
      repo().confirm(id),
      throwsA(isA<RateUnavailableException>()),
    );
    expect(await pending(), hasLength(1));
    // A rate typed by the user confirms it.
    await repo().confirm(
      id,
      dayRate: DayRate(Rate.tryParse('50')!, 'EGP', RateKind.manual),
    );
    expect(await pending(), isEmpty);
    expect((await items()).single.dayRate?.rate, Rate.tryParse('50'));
  });

  test(
    'a foreign Pending Entry with no rate can be edited with a typed one',
    () async {
      final id = await logPending(Money(2000, 'USD'));
      await repo().update(
        id,
        amount: Money(3000, 'USD'),
        dayRate: DayRate(Rate.tryParse('50')!, 'EGP', RateKind.manual),
      );
      final edited = (await pending()).single;
      expect(edited.amount, Money(3000, 'USD'));
      expect(edited.dayRate?.rate, Rate.tryParse('50'));
      expect(edited.dayRate?.to, 'EGP');
      // It still waits in the Inbox, and confirming needs nothing more.
      await repo().confirm(id);
      expect((await items()).single.dayRate?.kind, RateKind.manual);
    },
  );

  test('a rate is refused for a Pending Entry in the home currency', () async {
    final id = await logPending(egp(5000));
    await expectLater(
      repo().update(
        id,
        dayRate: DayRate(Rate.tryParse('50')!, 'EGP', RateKind.manual),
      ),
      throwsArgumentError,
    );
  });

  test('a foreign Pending Entry takes the fetched rate on confirm', () async {
    source.rates['USD>EGP'] = '51';
    final id = await logPending(Money(2000, 'USD'));
    await repo().confirm(id);
    expect((await items()).single.dayRate?.rate, Rate.tryParse('51'));
  });

  test('an Account that was deleted blocks confirming', () async {
    final accounts = c.read(accountsRepositoryProvider);
    final bank = await accounts.createBankAccount(name: 'CIB', currency: 'EGP');
    final id = await repo().logPendingExpense(
      title: 'Test',
      accountId: bank,
      amount: egp(5000),
      categoryId: food,
      paidDate: day,
    );
    await accounts.delete(bank);
    await expectLater(
      repo().confirm(id),
      throwsA(isA<ConfirmBlockedException>()),
    );
  });
}
