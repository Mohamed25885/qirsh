import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/database.dart';
import 'package:qirsh/data/entries_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry_item.dart';
import 'package:qirsh/domain/ledger.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/rate.dart';
import 'package:qirsh/features/entries/entries_providers.dart';

import '../helpers.dart';

Money egp(int minor) => Money(minor, 'EGP');
Money usd(int minor) => Money(minor, 'USD');

void main() {
  late ProviderContainer c;
  late FakeClock clock;
  late FakeRateSource source;
  late String egpWallet, usdWallet, bank, foodId, feesId, petsId, work, trip;
  final day = CalendarDay(2026, 12, 12);

  setUp(() async {
    clock = FakeClock();
    source = FakeRateSource()..rates['USD>EGP'] = '50';
    c = makeContainer(clock: clock, rates: source);
    await c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP');
    final accounts = c.read(accountsRepositoryProvider);
    egpWallet = AccountsRepository.cashWalletId('EGP');
    usdWallet = (await accounts.cashWallet('USD')).id;
    bank = await accounts.createBankAccount(name: 'CIB', currency: 'EGP');
    final categories = await latest(c, categoriesProvider.future);
    foodId = categories.first.id;
    feesId = categories.firstWhere((x) => x.builtIn == 'fees').id;
    petsId = await c.read(categoriesRepositoryProvider).add('Pets');
    work = await c.read(tagsRepositoryProvider).add('work');
    trip = await c.read(tagsRepositoryProvider).add('trip');
  });

  EntriesRepository repo() => c.read(entriesRepositoryProvider);
  Future<List<EntryItem>> items() => latest(c, entryItemsProvider.future);
  Future<List<EntryItem>> deleted() => latest(c, deletedEntriesProvider.future);
  Future<Entry> row(String id) async {
    final db = c.read(databaseProvider);
    return (db.select(db.entries)..where((e) => e.id.equals(id))).getSingle();
  }

  Future<Money> balanceOf(String id) async => (await latest(
    c,
    balancesProvider.future,
  )).firstWhere((b) => b.account.id == id).balance;
  Future<CashFlow> flow() async =>
      (await latest<CashFlow?>(c, thisMonthCashFlowProvider.future))!;
  void later(Duration d) => clock.now = clock.now.add(d);

  Future<String> expense({
    Money? amount,
    CalendarDay? on,
    String? account,
    String? category,
    Set<String> tags = const {},
  }) => repo().logExpense(
    title: 'Test',
    accountId: account ?? egpWallet,
    amount: amount ?? egp(1000),
    categoryId: category ?? foodId,
    paidDate: on ?? day,
    tagIds: tags,
  );

  group('listing', () {
    test(
      'Entries come newest Paid Date first, with Legs, Category and Tags',
      () async {
        final old = await expense(on: CalendarDay(2026, 12, 1));
        final tagged = await expense(
          amount: egp(2500),
          category: petsId,
          tags: {work, trip},
        );
        final list = await items();
        expect(list.map((e) => e.id), [tagged, old]);
        expect(list.first.categoryId, petsId);
        expect(list.first.tagIds, {work, trip});
        expect(list.first.legs.single.amount, egp(-2500));
        expect(list.first.paidDate, day);
      },
    );

    test('every Entry type can carry Tags', () async {
      final i = await repo().logIncome(
        title: 'Test',
        accountId: bank,
        amount: egp(100),
        paidDate: day,
        tagIds: {work},
      );
      final t = await repo().logTransfer(
        title: 'Test',
        fromAccountId: bank,
        toAccountId: egpWallet,
        amount: egp(100),
        paidDate: day,
        tagIds: {trip},
      );
      final list = {for (final e in await items()) e.id: e};
      expect(list[i]!.tagIds, {work});
      expect(list[t]!.tagIds, {trip});
      expect(list[t]!.legs.length, 2);
    });

    test('a foreign Entry lists with its kept Day\'s Rate', () async {
      await expense(account: usdWallet, amount: usd(100));
      final e = (await items()).single;
      expect(e.dayRate!.rate.toString(), '50');
      expect(e.dayRate!.to, 'EGP');
    });
  });

  group('edit', () {
    test('changes the values, moves the balance and updates the HLC', () async {
      final id = await expense(tags: {work});
      final before = (await row(id)).hlc;
      later(const Duration(minutes: 1));
      await repo().update(
        id,
        amount: egp(4000),
        categoryId: petsId,
        paidDate: CalendarDay(2026, 12, 10),
        tagIds: {trip},
        accountId: bank,
      );
      final e = (await items()).single;
      expect(e.amount, egp(4000));
      expect(e.categoryId, petsId);
      expect(e.paidDate, CalendarDay(2026, 12, 10));
      expect(e.tagIds, {trip});
      expect(e.legs.single.accountId, bank);
      expect((await row(id)).hlc.compareTo(before), greaterThan(0));
      expect(await balanceOf(bank), egp(-4000));
      expect(await balanceOf(egpWallet), egp(0));
      expect((await flow()).moneyOut, egp(4000));
    });

    test(
      'keeps the stored Day\'s Rate when the amount and day change',
      () async {
        final id = await expense(account: usdWallet, amount: usd(100));
        // Rates have moved, and 1 Dec was never fetched: nothing may look again.
        source.rates['USD>EGP'] = '99';
        await repo().update(
          id,
          amount: usd(200),
          paidDate: CalendarDay(2026, 12, 1),
        );
        final e = await row(id);
        expect(e.dayRate, '50');
        expect(e.dayRateKind, RateKind.fetched);
        expect((await flow()).moneyOut, egp(10000));
        expect(source.calls.length, 1);
      },
    );

    test('a typed rate replaces it, and is marked as typed', () async {
      final id = await expense(account: usdWallet, amount: usd(100));
      await repo().update(
        id,
        dayRate: DayRate(Rate.tryParse('51.5')!, 'EGP', RateKind.manual),
      );
      final e = await row(id);
      expect(e.dayRate, '51.5');
      expect(e.dayRateKind, RateKind.manual);
      expect((await flow()).moneyOut, egp(5150));
    });

    test('an Entry in the Default Currency takes no rate', () async {
      final id = await expense();
      expect(
        () => repo().update(
          id,
          dayRate: DayRate(Rate.tryParse('2')!, 'EGP', RateKind.manual),
        ),
        throwsArgumentError,
      );
    });

    test(
      'refuses an Account in another currency, or a Category on Income',
      () async {
        final id = await expense();
        expect(
          () => repo().update(id, accountId: usdWallet),
          throwsArgumentError,
        );
        expect(() => repo().update(id, amount: usd(100)), throwsArgumentError);
        final income = await repo().logIncome(
          title: 'Test',
          accountId: bank,
          amount: egp(100),
          paidDate: day,
        );
        expect(
          () => repo().update(income, categoryId: foodId),
          throwsArgumentError,
        );
        expect(
          () => repo().update('nope', amount: egp(1)),
          throwsArgumentError,
        );
        expect(() => repo().update(id, amount: egp(0)), throwsArgumentError);
      },
    );

    test('a Transfer\'s amount changes on both Legs', () async {
      final id = await repo().logTransfer(
        title: 'Test',
        fromAccountId: bank,
        toAccountId: egpWallet,
        amount: egp(100),
        paidDate: day,
      );
      await repo().update(id, amount: egp(300));
      expect(await balanceOf(bank), egp(-300));
      expect(await balanceOf(egpWallet), egp(300));
    });

    test('an Exchange changes its day and Tags only', () async {
      final id = await repo().logExchange(
        title: 'Test',
        feeTitle: 'Fee',
        fromAccountId: egpWallet,
        toAccountId: usdWallet,
        sent: egp(5000),
        received: usd(100),
        paidDate: day,
      );
      expect(() => repo().update(id, amount: egp(1)), throwsArgumentError);
      await repo().update(
        id,
        paidDate: CalendarDay(2026, 12, 3),
        tagIds: {work},
      );
      final e = (await items()).single;
      expect(e.paidDate, CalendarDay(2026, 12, 3));
      expect(e.tagIds, {work});
    });

    test('a linked Refund keeps its Expense\'s Category', () async {
      final ex = await expense(category: feesId);
      final refund = await repo().logRefund(
        title: 'Test',
        accountId: egpWallet,
        amount: egp(100),
        paidDate: day,
        refundOfEntryId: ex,
      );
      expect(
        () => repo().update(refund, categoryId: foodId),
        throwsArgumentError,
      );
    });
  });

  group('edit validation', () {
    test('an unknown Category or Tag is an ArgumentError', () async {
      final id = await expense();
      await expectLater(
        repo().update(id, categoryId: 'nope'),
        throwsA(isA<ArgumentError>()),
      );
      await expectLater(
        repo().update(id, tagIds: {work, 'nope'}),
        throwsA(isA<ArgumentError>()),
      );
      // Nothing was half-written.
      expect((await items()).single.tagIds, isEmpty);
    });

    test('an Entry with no Legs is an ArgumentError', () async {
      final id = await expense();
      final db = c.read(databaseProvider);
      await db.delete(db.legs).go();
      await expectLater(
        repo().update(id, paidDate: day),
        throwsA(isA<ArgumentError>()),
      );
    });
  });

  group('delete, restore and purge', () {
    test(
      'a deleted Entry leaves the list, the balance and the totals',
      () async {
        final id = await expense(amount: egp(700));
        expect(await balanceOf(egpWallet), egp(-700));
        await repo().delete(id);
        expect(await items(), isEmpty);
        expect(await balanceOf(egpWallet), egp(0));
        expect((await flow()).moneyOut, egp(0));
        expect((await deleted()).single.id, id);
      },
    );

    test('Restore brings it back with a newer stamp', () async {
      final id = await expense(amount: egp(700));
      await repo().delete(id);
      final stamp = (await row(id)).hlc;
      later(const Duration(days: 29));
      expect(await repo().restore(id), isTrue);
      expect((await items()).single.id, id);
      expect(await deleted(), isEmpty);
      expect(await balanceOf(egpWallet), egp(-700));
      expect((await row(id)).hlc.compareTo(stamp), greaterThan(0));
    });

    test(
      'after 30 days it is no longer offered, cannot be restored, and is purged',
      () async {
        final id = await expense(tags: {work});
        await repo().delete(id);
        later(const Duration(days: 30, minutes: 1));
        expect(await deleted(), isEmpty);
        expect(await repo().restore(id), isFalse);
        expect(await repo().purgeExpired(), 1);
        final db = c.read(databaseProvider);
        expect(await db.select(db.entries).get(), isEmpty);
        expect(await db.select(db.legs).get(), isEmpty);
        expect(await db.select(db.entryTags).get(), isEmpty);
        expect(await repo().purgeExpired(), 0);
      },
    );

    test('a purge keeps a bare Delete Marker: id, stamp, deleted', () async {
      final id = await expense();
      await repo().delete(id);
      final stamp = (await row(id)).hlc;
      later(const Duration(days: 31));
      await repo().purgeExpired();
      final db = c.read(databaseProvider);
      final marker = await db.select(db.deleteMarkers).getSingle();
      expect(marker.id, id);
      expect(marker.hlc, stamp);
      expect(marker.deleted, isTrue);
      // It is not an Entry, so nothing lists, counts or restores it.
      expect(await items(), isEmpty);
      expect(await deleted(), isEmpty);
      expect(await repo().restore(id), isFalse);
    });

    test(
      'Restore is refused while an Account of the Entry is deleted',
      () async {
        final id = await expense(account: bank);
        await repo().delete(id);
        await c.read(accountsRepositoryProvider).delete(bank);
        await expectLater(
          repo().restore(id),
          throwsA(isA<RestoreBlockedException>()),
        );
        expect((await row(id)).deleted, isTrue);
        expect(await items(), isEmpty);
      },
    );

    test(
      'Restore is refused when either side of a Transfer is deleted',
      () async {
        final id = await repo().logTransfer(
          title: 'Test',
          fromAccountId: bank,
          toAccountId: egpWallet,
          amount: egp(100),
          paidDate: day,
        );
        await repo().delete(id);
        await c.read(accountsRepositoryProvider).delete(bank);
        await expectLater(
          repo().restore(id),
          throwsA(isA<RestoreBlockedException>()),
        );
      },
    );

    test('a recent delete is not purged', () async {
      final id = await expense();
      await repo().delete(id);
      later(const Duration(days: 29));
      expect(await repo().purgeExpired(), 0);
      expect((await deleted()).single.id, id);
    });

    test(
      'purging an Expense unlinks a Refund of it, which keeps its Category',
      () async {
        final ex = await expense(category: feesId);
        final refund = await repo().logRefund(
          title: 'Test',
          accountId: egpWallet,
          amount: egp(100),
          paidDate: day,
          refundOfEntryId: ex,
        );
        await repo().delete(ex);
        final before = (await row(refund)).hlc;
        later(const Duration(days: 31));
        await repo().purgeExpired();
        final r = await row(refund);
        expect(r.refundOfEntryId, isNull);
        expect(r.categoryId, feesId);
        // Clearing the link is a change to a synced record, so it is stamped.
        expect(r.hlc.compareTo(before), greaterThan(0));
      },
    );
  });

  test(
    'listing and purging work for far more Entries than SQLite variables',
    () async {
      final db = c.read(databaseProvider);
      const n = 32800; // above SQLite's default 32766 variables
      await db.customStatement(
        'WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i + 1 FROM n '
        'WHERE i < $n) INSERT INTO entries (id, hlc, deleted, type, paid_date) '
        "SELECT 'e' || i, '2026-12-12T09:00:00.000Z-0001-test-node', 1, "
        "'expense', '2026-12-12' FROM n",
      );
      await db.customStatement(
        "INSERT INTO legs (id, entry_id, account_id, amount, currency) "
        "SELECT 'l' || id, id, '$egpWallet', -100, 'EGP' FROM entries",
      );
      expect(await deleted(), hasLength(n));
      later(const Duration(days: 31));
      expect(await repo().purgeExpired(), n);
      expect(await db.select(db.legs).get(), isEmpty);
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test('legs of an Entry are untouched by editing another', () async {
    final a = await expense(amount: egp(100));
    await expense(amount: egp(200));
    await repo().update(a, amount: egp(300));
    final list = await items();
    expect(list.map((e) => e.amount.minorUnits).toSet(), {200, 300});
    expect(list.every((e) => e.legs.length == 1), isTrue);
    expect(LegDraft('x', egp(1)), LegDraft('x', egp(1)));
  });
}
