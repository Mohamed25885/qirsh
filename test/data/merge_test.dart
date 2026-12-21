import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/core/backup_crypto.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/merge_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/account.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry.dart';
import 'package:qirsh/domain/installment.dart';
import 'package:qirsh/domain/merge.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/recurrence.dart';
import 'package:qirsh/domain/recurring_rule.dart';
import 'package:qirsh/features/backup/backup_providers.dart';
import 'package:qirsh/features/entries/entries_providers.dart';

import '../helpers.dart';

/// Two phones that import each other's Backups (ADR 0007, 0044).
class Phone {
  Phone(this.node) : clock = FakeClock()..now = DateTime.utc(2026, 12, 12, 9) {
    c = makeContainer(clock: clock, node: node);
  }

  final String node;
  final FakeClock clock;
  late final ProviderContainer c;

  static const wins = ConflictPolicy.newerWins, ask = ConflictPolicy.askMe;
  static final wallet = AccountsRepository.cashWalletId('EGP');

  void at(int minute) =>
      clock.now = DateTime.utc(2026, 12, 12, 9).add(Duration(minutes: minute));

  Future<MergeResult> import(
    Phone other, [
    ConflictPolicy policy = wins,
  ]) async {
    final keys = await other.keys;
    final file = (await other.c.read(backupRepositoryProvider).export(keys))
        .file;
    return c
        .read(backupRepositoryProvider)
        .mergeWith(file, RecoveryCodeSecret(keys.recoveryCode), policy);
  }

  late final Future<BackupKeys> keys = const BackupCrypto().newKeys(
    passphrase: 'four calm words here',
    recoveryCode: BackupCrypto.newRecoveryCode(),
  );

  Future<String> category(String builtIn) async => (await latest(
    c,
    categoriesProvider.future,
  )).firstWhere((x) => x.builtIn == builtIn).id;

  Future<String> spend(
    String title,
    int pounds, {
    String? on,
    String category = 'food',
  }) async => c
      .read(entriesRepositoryProvider)
      .logExpense(
        title: title,
        accountId: on ?? wallet,
        amount: Money(pounds * 100, 'EGP'),
        categoryId: await this.category(category),
        paidDate: CalendarDay(2026, 12, 12),
        tagIds: const {},
      );

  Future<void> edit(String id, int pounds) => c
      .read(entriesRepositoryProvider)
      .update(id, amount: Money(pounds * 100, 'EGP'));

  Future<void> delete(String id) =>
      c.read(entriesRepositoryProvider).delete(id);

  /// The amount of Entry [id] here in pounds, or null when it is deleted.
  Future<int?> amount(String id) async {
    final db = c.read(databaseProvider);
    final e = await (db.select(
      db.entries,
    )..where((e) => e.id.equals(id))).getSingleOrNull();
    if (e == null || e.deleted) return null;
    final leg = await (db.select(
      db.legs,
    )..where((l) => l.entryId.equals(id))).getSingle();
    return -leg.amount ~/ 100;
  }

  Future<List<RecordConflict>> conflicts() =>
      c.read(mergeRepositoryProvider).watchConflicts().first;

  /// Everything two equal phones share: all records, without what each phone
  /// keeps about its Merges and without the ids of Legs.
  Future<Map<String, Object?>> data() async {
    final db = c.read(databaseProvider);
    return {
      for (final t in db.allTables)
        if (!t.actualTableName.startsWith('merge_'))
          t.actualTableName: {
            for (final r
                in await db
                    .customSelect('SELECT * FROM ${t.actualTableName}')
                    .get())
              (Map.of(r.data)..removeWhere(
                    (k, _) => t.actualTableName == 'legs' && k == 'id',
                  ))
                  .toString(),
          },
    };
  }
}

void main() {
  late Phone a, b;

  /// Both phones start equal, with [seed]'s records.
  Future<T> start<T>(Future<T> Function(Phone p) seed) async {
    a = Phone('a');
    b = Phone('b');
    await a.c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP');
    await a.c.read(accountsRepositoryProvider).ensureCashWallet('EGP');
    final made = await seed(a);
    await b.import(a);
    a.at(10);
    b.at(20);
    return made;
  }

  /// Each imports the other's Backup made before either import, and both end
  /// equal.
  Future<void> exchange([ConflictPolicy policy = Phone.wins]) async {
    final keysA = await a.keys;
    final file = (await a.c.read(backupRepositoryProvider).export(keysA)).file;
    await a.import(b, policy);
    await b.c
        .read(backupRepositoryProvider)
        .mergeWith(file, RecoveryCodeSecret(keysA.recoveryCode), policy);
  }

  test('new records, edits and deletes of both phones end up on both, and '
      'they are equal', () async {
    final (one, two) = await start(
      (p) async => (await p.spend('One', 10), await p.spend('Two', 20)),
    );
    final mine = await a.spend('From a', 1);
    final yours = await b.spend('From b', 2);
    await a.edit(one, 11);
    await b.delete(two);
    await exchange();
    expect(await a.data(), await b.data());
    for (final p in [a, b]) {
      expect(await p.amount(mine), 1);
      expect(await p.amount(yours), 2);
      expect(await p.amount(one), 11);
      expect(await p.amount(two), isNull);
    }
    // Again: nothing more to do.
    expect(await a.import(b), (changed: 0, conflicts: 0));
  });

  test('the newer whole record wins, a delete included', () async {
    final ids = await start(
      (p) async => [for (var i = 0; i < 3; i++) await p.spend('$i', 10)],
    );
    // b's clock is ahead: its changes are the newer ones.
    await a.edit(ids[0], 100);
    await b.edit(ids[0], 200);
    await a.edit(ids[1], 100);
    await b.delete(ids[1]);
    await b.delete(ids[2]);
    a.at(30);
    await a.edit(ids[2], 300);
    await exchange();
    expect(await a.data(), await b.data());
    expect(await a.amount(ids[0]), 200);
    expect(await a.amount(ids[1]), isNull);
    expect(await a.amount(ids[2]), 300);
  });

  test('a purged Entry stays gone, unless it was edited later', () async {
    final (gone, back) = await start(
      (p) async => (await p.spend('Gone', 10), await p.spend('Back', 10)),
    );
    await a.delete(gone);
    await a.delete(back);
    await b.edit(back, 50);
    a.at(60 * 24 * 40);
    await a.c.read(entriesRepositoryProvider).purgeExpired();
    await exchange();
    for (final p in [a, b]) {
      expect(await p.amount(gone), isNull);
      expect(await p.amount(back), 50);
    }
    expect(
      (await a.data())['delete_markers'],
      (await b.data())['delete_markers'],
    );
  });

  test('Ask me keeps this phone\'s version until the user picks, and the pick '
      'wins everywhere', () async {
    final (one, two) = await start(
      (p) async => (await p.spend('One', 10), await p.spend('Two', 10)),
    );
    for (final id in [one, two]) {
      await a.edit(id, 100);
      await b.edit(id, 200);
    }
    final only = await b.spend('Only b', 5);
    expect(await a.import(b, Phone.ask), (changed: 1, conflicts: 2));
    expect(await a.amount(one), 100);
    expect(await a.amount(only), 5);
    final waiting = await a.conflicts();
    expect({for (final c in waiting) c.here.id}, {one, two});
    expect(waiting.first.here.hlc, isNot(waiting.first.there.hlc));
    // Importing again changes nothing: it still waits.
    expect(await a.import(b, Phone.ask), (changed: 0, conflicts: 2));
    expect(await a.import(b), (changed: 0, conflicts: 2));

    final merge = a.c.read(mergeRepositoryProvider);
    await merge.resolve(one, useOther: true);
    await merge.resolve(two, useOther: false);
    expect(await a.conflicts(), isEmpty);
    expect(await a.amount(one), 200);
    expect(await a.amount(two), 100);
    // b had not seen a's versions, but a had seen b's: no question there.
    expect((await b.import(a, Phone.ask)).conflicts, 0);
    expect(await b.amount(one), 200);
    expect(await b.amount(two), 100);
    expect(await a.data(), await b.data());
  });

  test('Ask me asks only about what both changed since they last '
      'merged', () async {
    final id = await start((p) => p.spend('One', 10));
    await a.edit(id, 100);
    await b.import(a, Phone.ask);
    await b.edit(id, 200);
    expect(await a.import(b, Phone.ask), (changed: 1, conflicts: 0));
    expect(await a.amount(id), 200);
  });

  test('a change after a Merge is newer, even from a phone whose clock is '
      'behind', () async {
    final id = await start((p) => p.spend('One', 10));
    b.at(600);
    await b.edit(id, 200);
    await a.import(b);
    await a.edit(id, 300);
    await b.import(a);
    expect(await b.amount(id), 300);
  });

  test('an occurrence confirmed on one phone is not undone by the other '
      'making it later', () async {
    await start(
      (p) async => p.c
          .read(recurringRepositoryProvider)
          .add(
            RecurringRule.draft(
              kind: EntryType.expense,
              name: 'Gym',
              accountId: Phone.wallet,
              amount: Money(30000, 'EGP'),
              recurrence: Recurrence(RecurrenceUnit.months, 1),
              start: CalendarDay(2026, 12, 13),
              categoryId: await p.category('health'),
            ),
          ),
    );
    final day = CalendarDay(2026, 12, 13);
    a.at(60 * 24);
    await a.c.read(recurringRepositoryProvider).generateDue(day);
    final db = a.c.read(databaseProvider);
    final made = (await db.select(db.entries).get()).single;
    await a.c.read(entriesRepositoryProvider).confirm(made.id);
    b.at(60 * 30);
    await b.c.read(recurringRepositoryProvider).generateDue(day);
    await exchange(Phone.ask);
    expect(await a.conflicts(), isEmpty);
    for (final p in [a, b]) {
      final d = p.c.read(databaseProvider);
      expect(
        (await d.select(d.entries).get()).single.status,
        EntryStatus.confirmed,
      );
    }
    expect(await a.data(), await b.data());
  });

  test('an Installment paid on both phones counts once', () async {
    final plan = await start(
      (p) => p.c
          .read(installmentsRepositoryProvider)
          .addPlan(
            name: 'Laptop',
            principal: Money(120000, 'EGP'),
            rateBp: 0,
            method: FinancingMethod.flat,
            months: 12,
            firstDue: CalendarDay(2026, 12, 1),
            accountId: Phone.wallet,
          ),
    );
    final id = (await (() async {
      final db = a.c.read(databaseProvider);
      return db.select(db.entries).get();
    })()).single.id;
    for (final p in [a, b]) {
      await p.c.read(entriesRepositoryProvider).confirm(id);
    }
    await exchange();
    for (final p in [a, b]) {
      final db = p.c.read(databaseProvider);
      final paid = await db.select(db.installmentPayments).get();
      expect(paid.single.planId, plan);
      expect(paid.single.amount, 10000);
    }
    expect(await a.data(), await b.data());
  });

  test('what one phone deleted and the other still used is repaired the same '
      'way on both', () async {
    final (bank, spare) = await start((p) async {
      final accounts = p.c.read(accountsRepositoryProvider);
      return (
        await accounts.createBankAccount(name: 'CIB', currency: 'EGP'),
        await accounts.createCashWallet(currency: 'EGP', title: 'Travel'),
      );
    });
    // a deletes the empty bank and the Category; b uses both.
    await a.c.read(accountsRepositoryProvider).delete(bank);
    await a.c
        .read(categoriesRepositoryProvider)
        .delete(await a.category('gifts'), moveTo: await a.category('food'));
    final gift = await b.spend('Gift', 40, on: bank, category: 'gifts');
    // Each makes another wallet the default.
    await a.c
        .read(accountsRepositoryProvider)
        .updateCashWallet(spare, title: 'Travel', makeDefault: true);
    await exchange();
    expect(await a.data(), await b.data());
    for (final p in [a, b]) {
      final db = p.c.read(databaseProvider);
      final accounts = await db.select(db.accounts).get();
      expect(accounts.singleWhere((x) => x.id == bank).deleted, isFalse);
      expect(
        accounts
            .where((x) => x.type == AccountType.cashWallet && x.isDefault)
            .single
            .id,
        spare,
      );
      final entry = await (db.select(
        db.entries,
      )..where((e) => e.id.equals(gift))).getSingle();
      expect(entry.categoryId, await p.category('other'));
    }
  });

  test('a wrong secret or a failure half way changes nothing', () async {
    await start((p) => p.spend('One', 10));
    await b.spend('Two', 20);
    final before = await a.data();
    final file = (await b.c.read(backupRepositoryProvider).export(await b.keys))
        .file;
    await expectLater(
      a.c
          .read(backupRepositoryProvider)
          .mergeWith(file, const PassphraseSecret('nope'), Phone.wins),
      throwsA(isA<BackupException>()),
    );
    // The last step fails.
    final db = a.c.read(databaseProvider);
    await db.customStatement(
      'CREATE TRIGGER no BEFORE INSERT ON merge_seen '
      "BEGIN SELECT RAISE(ABORT, 'no'); END",
    );
    await expectLater(a.import(b), throwsA(anything));
    expect(await a.data(), before);
  });
}
