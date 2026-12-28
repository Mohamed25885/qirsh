import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/core/backup_crypto.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/database.dart';
import 'package:qirsh/data/goals_repository.dart';
import 'package:qirsh/data/merge_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/account.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry.dart';
import 'package:qirsh/domain/installment.dart';
import 'package:qirsh/domain/merge.dart';
import 'package:qirsh/domain/message_reader.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/receipt_rules.dart';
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
    now: DateTime.utc(2026, 12),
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

  Future<List<Entry>> entries() {
    final db = c.read(databaseProvider);
    return db.select(db.entries).get();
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

  Future<String> gym(Phone p) async => p.c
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
      );
  final due = CalendarDay(2026, 12, 13);

  /// a makes the occurrence and does [decide] to it; b makes it a while later.
  Future<String> bothMakeGym(Future<void> Function(String id) decide) async {
    await start(gym);
    a.at(60 * 24);
    await a.c.read(recurringRepositoryProvider).generateDue(due);
    final id = (await a.entries()).single.id;
    await decide(id);
    b.at(60 * 30);
    await b.c.read(recurringRepositoryProvider).generateDue(due);
    return id;
  }

  test('an occurrence confirmed on one phone is not undone by the other '
      'making it later, however often they import', () async {
    await bothMakeGym(
      (id) => a.c.read(entriesRepositoryProvider).confirm(id),
    );
    for (var i = 0; i < 2; i++) {
      for (final (to, from) in [(a, b), (b, a)]) {
        expect((await to.import(from, Phone.ask)).conflicts, 0);
        expect((await a.entries()).single.status, EntryStatus.confirmed);
      }
      expect((await b.entries()).single.status, EntryStatus.confirmed);
    }
    expect(await a.data(), await b.data());
  });

  test('an amount set on a Pending occurrence is not undone by the other '
      'phone making it later', () async {
    final id = await bothMakeGym((id) => a.edit(id, 450));
    await exchange();
    expect(await a.amount(id), 450);
    expect(await b.amount(id), 450);
  });

  /// Both ways, twice: nothing may flip back on a later import.
  Future<void> rounds() async {
    for (var i = 0; i < 2; i++) {
      await a.import(b);
      await b.import(a);
    }
    expect(await a.data(), await b.data());
  }

  Future<RecurringRule> gymAt(Phone p, int pounds) async => RecurringRule.draft(
    kind: EntryType.expense,
    name: 'Gym',
    accountId: Phone.wallet,
    amount: Money(pounds * 100, 'EGP'),
    recurrence: Recurrence(RecurrenceUnit.months, 1),
    start: due,
    categoryId: await p.category('health'),
  );

  for (final (what, change) in <(String, Future<void> Function(String))>[
    (
      'edits the rule',
      (rule) async => b.c
          .read(recurringRepositoryProvider)
          .update(rule, await gymAt(b, 350), due),
    ),
    (
      'deletes its Category',
      (_) async => b.c
          .read(categoriesRepositoryProvider)
          .delete(
            await b.category('health'),
            moveTo: await b.category('food'),
          ),
    ),
  ]) {
    test('a payment stays confirmed when the other phone later $what', () async {
      final rule = await start(gym);
      for (final p in [a, b]) {
        p.at(60 * 24);
        await p.c.read(recurringRepositoryProvider).generateDue(due);
      }
      final id = (await a.entries()).single.id;
      await a.c.read(entriesRepositoryProvider).confirm(id);
      b.at(60 * 25);
      await change(rule);
      await rounds();
      expect((await b.entries()).single.status, EntryStatus.confirmed);
      expect(await b.amount(id), 300);
    });
  }

  test('an occurrence both phones made follows the newer rule', () async {
    final rule = await start(gym);
    await a.c
        .read(recurringRepositoryProvider)
        .update(rule, await gymAt(a, 250), CalendarDay(2026, 12, 12));
    for (final p in [a, b]) {
      p.at(60 * 24);
      await p.c.read(recurringRepositoryProvider).generateDue(due);
    }
    await rounds();
    expect(await a.amount((await a.entries()).single.id), 250);
  });

  test('a discarded occurrence stays discarded, and one restored after that '
      'comes back', () async {
    final id = await bothMakeGym(
      (id) => a.c.read(entriesRepositoryProvider).discard(id),
    );
    await a.import(b);
    await b.import(a);
    expect(await b.amount(id), isNull);
    expect(await b.c.read(entriesRepositoryProvider).restore(id), isTrue);
    await a.import(b);
    expect(await a.amount(id), 300);
  });

  test('a waiting Conflict is asked about on the other phone too, and stays '
      'until someone picks', () async {
    final id = await start((p) => p.spend('One', 10));
    await b.edit(id, 200);
    a.at(30);
    await a.edit(id, 100);
    expect((await a.import(b, Phone.ask)).conflicts, 1);
    expect((await b.import(a, Phone.ask)).conflicts, 1);
    expect(await b.amount(id), 200);
    expect((await a.import(b, Phone.ask)).conflicts, 1);
    b.at(40);
    await b.c.read(mergeRepositoryProvider).resolve(id, useOther: false);
    expect((await a.import(b, Phone.ask)).conflicts, 0);
    expect(await a.amount(id), 200);
  });

  test('a third phone is asked about a waiting Conflict it gets', () async {
    final id = await start((p) => p.spend('One', 10));
    final x = Phone('x');
    await x.import(a);
    await a.edit(id, 100);
    await b.edit(id, 200);
    await a.import(b, Phone.ask);
    expect((await x.import(a, Phone.ask)).conflicts, 1);
    // x changes it without picking: b's edit was still never settled.
    x.at(60);
    await x.edit(id, 300);
    expect((await b.import(x, Phone.ask)).conflicts, 1);
    expect(await b.amount(id), 200);
    // Under Newer wins, the newest of the three is taken at once.
    expect((await a.import(x)).conflicts, 0);
    expect(await a.amount(id), 300);
  });

  Future<String> laptop(Phone p, {CalendarDay? firstDue}) => p.c
      .read(installmentsRepositoryProvider)
      .addPlan(
        name: 'Laptop',
        principal: Money(120000, 'EGP'),
        rateBp: 0,
        method: FinancingMethod.flat,
        months: 12,
        firstDue: firstDue ?? CalendarDay(2026, 12, 1),
        accountId: Phone.wallet,
      );

  test('picking a payment brings its Pending Installment in step', () async {
    final plan = await start(laptop);
    final pending = (await a.entries()).single.id;
    final payment = await a.c
        .read(installmentsRepositoryProvider)
        .payInstallment(
          planId: plan,
          index: 0,
          amount: Money(4000, 'EGP'),
          accountId: Phone.wallet,
          paidDate: due,
        );
    await b.import(a);
    expect(await b.amount(pending), 60);
    a.at(40);
    b.at(41);
    await a.edit(payment, 50);
    await b.edit(payment, 90);
    expect((await a.import(b, Phone.ask)).conflicts, 1);
    expect(await a.amount(pending), 50);
    await a.c.read(mergeRepositoryProvider).resolve(payment, useOther: true);
    expect(await a.amount(pending), 10);
  });

  test('a payment stays when the other phone deletes the plan, or pays the '
      'same Installment from it', () async {
    for (final pays in [false, true]) {
      final plan = await start(laptop);
      final id = (await a.entries()).single.id;
      await a.c.read(entriesRepositoryProvider).confirm(id);
      b.at(30);
      final plans = b.c.read(installmentsRepositoryProvider);
      if (pays) {
        await plans.payInstallment(
          planId: plan,
          index: 0,
          amount: Money(10000, 'EGP'),
          accountId: Phone.wallet,
          paidDate: due,
        );
      } else {
        await plans.deletePlan(plan);
      }
      await rounds();
      expect(await b.amount(id), 100);
    }
  });

  test('Ask me does not ask about a Pending Installment both phones '
      'made', () async {
    final plan = await start((p) => laptop(p, firstDue: due));
    a.at(60 * 24);
    b.at(60 * 25);
    for (final p in [a, b]) {
      await p.c.read(installmentsRepositoryProvider).generateDue(due);
    }
    final id = (await b.entries()).single.id;
    await a.c
        .read(installmentsRepositoryProvider)
        .payInstallment(
          planId: plan,
          index: 0,
          amount: Money(4000, 'EGP'),
          accountId: Phone.wallet,
          paidDate: due,
        );
    expect((await a.import(b, Phone.ask)).conflicts, 0);
    expect((await b.import(a, Phone.ask)).conflicts, 0);
    expect(await a.amount(id), 60);
    expect(await b.amount(id), 60);
  });

  test('phones that repaired a record differently end up equal', () async {
    await start((p) async {});
    await a.c
        .read(categoriesRepositoryProvider)
        .delete(await a.category('gifts'), moveTo: await a.category('food'));
    final gifts = await b.category('gifts');
    await b.spend('Gift', 40, category: 'gifts');
    await a.import(b); // the Expense moves to Other here
    b.at(50);
    await b.c
        .read(categoriesRepositoryProvider)
        .update(gifts, name: 'Presents', colour: null, icon: null);
    await a.import(b);
    await b.import(a);
    expect(await a.data(), await b.data());
  });

  test('a Conflict whose two versions are both gone is not shown', () async {
    final id = await start((p) => p.spend('One', 10));
    await b.edit(id, 200);
    await b.delete(id);
    await a.edit(id, 100);
    expect((await a.import(b, Phone.ask)).conflicts, 1);
    await a.delete(id);
    expect(await a.conflicts(), isEmpty);
  });

  test('an Installment paid on both phones counts once', () async {
    final plan = await start(laptop);
    final id = (await a.entries()).single.id;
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

  Future<Goal> goalOf(Phone p, String id) async =>
      (await p.c
              .read(goalsRepositoryProvider)
              .watchAll(CalendarDay(2026, 12, 12))
              .first)
          .singleWhere((f) => f.goal.id == id)
          .goal;

  Future<String> vietnam(Phone p) => p.c
      .read(goalsRepositoryProvider)
      .create(
        name: 'Vietnam',
        target: Money(2000000, 'EGP'),
        date: CalendarDay(2027, 3, 22),
        keptIn: 'EGP',
        parentId: Phone.wallet,
      );

  Future<void> retarget(Phone p, String id, int pounds) => p.c
      .read(goalsRepositoryProvider)
      .update(
        id,
        name: 'Vietnam',
        target: Money(pounds * 100, 'EGP'),
        date: CalendarDay(2027, 3, 22),
      );

  test('a Goal and what was put in it arrive on the other phone', () async {
    await start((p) async {});
    final id = await vietnam(a);
    await a.c
        .read(entriesRepositoryProvider)
        .logTransfer(
          title: 'Transfer',
          fromAccountId: Phone.wallet,
          toAccountId: (await goalOf(a, id)).accountId,
          amount: Money(5000, 'EGP'),
          paidDate: CalendarDay(2026, 12, 12),
        );
    await exchange();
    expect(await a.data(), await b.data());
    expect((await goalOf(b, id)).parentId, Phone.wallet);
  });

  test('People arrive on the other phone, and a new name never asks', () async {
    late String omar;
    await start((p) async {
      omar = (await p.c.read(peopleRepositoryProvider).named('Omar')).id;
    });
    await b.c.read(peopleRepositoryProvider).named('Sara');
    await a.c.read(peopleRepositoryProvider).splitWith([omar]);
    await exchange();
    expect(await a.data(), await b.data());
    expect(await a.conflicts(), isEmpty);
    expect(
      [
        for (final p in await b.c.read(peopleRepositoryProvider).watchAll().first)
          p.name,
      ],
      unorderedEquals(['Omar', 'Sara']),
    );
  });

  test('a Weekly Goal arrives as one, and stopping it does too', () async {
    await start((p) async {});
    final id = await a.c
        .read(goalsRepositoryProvider)
        .create(
          name: 'Rainy day',
          target: Money(50000, 'EGP'),
          every: GoalEvery.week,
          started: CalendarDay(2026, 12, 12),
          keptIn: 'EGP',
        );
    await a.c.read(goalsRepositoryProvider).link(id, (tripId: null));
    await a.c.read(goalsRepositoryProvider).setNotes(id, false);
    await exchange();
    final goal = await goalOf(b, id);
    expect((goal.every, goal.date), (GoalEvery.week, null));
    expect(goal.started, CalendarDay(2026, 12, 12));
    expect((goal.trip, goal.notes), ((tripId: null), false));
    await b.c
        .read(goalsRepositoryProvider)
        .close(goal.accountId, CalendarDay(2026, 12, 12));
    await exchange();
    expect(await a.data(), await b.data());
    final db = a.c.read(databaseProvider);
    expect((await db.select(db.goals).getSingle()).closedOn, '2026-12-12');
  });

  test('a Goal used on one phone stays a Past Goal when the other said '
      '"Not now" later', () async {
    final id = await start(vietnam);
    final account = (await goalOf(a, id)).accountId;
    await a.c
        .read(goalsRepositoryProvider)
        .close(account, CalendarDay(2026, 12, 12), reached: true);
    b.at(30);
    await b.c.read(goalsRepositoryProvider).tripAsked(id, 'trip');
    await exchange();
    expect(await a.data(), await b.data());
    for (final p in [a, b]) {
      final past = await p.c.read(goalsRepositoryProvider).watchPast().first;
      expect(past.single.reached, isTrue);
    }
  });

  test('a Goal stopped on one phone while the other put money in it runs on, '
      'and deleting it later is no Stop', () async {
    final id = await start(vietnam);
    final account = (await goalOf(a, id)).accountId;
    Future<void> move(Phone p, String from, String to) => p.c
        .read(entriesRepositoryProvider)
        .logTransfer(
          title: 'Transfer',
          fromAccountId: from,
          toAccountId: to,
          amount: Money(5000, 'EGP'),
          paidDate: CalendarDay(2026, 12, 12),
        );
    await move(b, Phone.wallet, account);
    b.at(30);
    await a.c
        .read(goalsRepositoryProvider)
        .close(account, CalendarDay(2026, 12, 12));
    await exchange();
    expect(await a.data(), await b.data());
    expect((await goalOf(a, id)).accountId, account);

    await move(a, account, Phone.wallet);
    await a.c.read(goalsRepositoryProvider).delete(id);
    final db = a.c.read(databaseProvider);
    expect((await db.select(db.goals).getSingle()).closedOn, isNull);
  });

  test('a Goal deleted on one phone while the other put money in it comes '
      'back', () async {
    final id = await start(vietnam);
    final account = (await goalOf(a, id)).accountId;
    await b.c
        .read(entriesRepositoryProvider)
        .logTransfer(
          title: 'Transfer',
          fromAccountId: Phone.wallet,
          toAccountId: account,
          amount: Money(5000, 'EGP'),
          paidDate: CalendarDay(2026, 12, 12),
        );
    b.at(30);
    await a.c.read(goalsRepositoryProvider).delete(id);
    await exchange();
    expect(await a.data(), await b.data());
    expect((await goalOf(a, id)).accountId, account);
  });

  test('a Goal edited after the other phone deleted it stays, and the user '
      'is asked once', () async {
    final id = await start(vietnam);
    await a.c.read(goalsRepositoryProvider).delete(id);
    await retarget(b, id, 30000);
    expect((await a.import(b, Phone.ask)).conflicts, 1);
    final account = (await a.conflicts()).single.here.id;
    a.at(30);
    await a.c.read(mergeRepositoryProvider).resolve(account, useOther: false);
    await b.import(a, Phone.ask);
    expect(await a.data(), await b.data());
    await expectLater(goalOf(b, id), throwsStateError);
    // Newer wins: the edit.
    final other = await start(vietnam);
    await a.c.read(goalsRepositoryProvider).delete(other);
    await retarget(b, other, 30000);
    await exchange();
    expect((await goalOf(a, other)).target, Money(3000000, 'EGP'));
  });

  test('two edits of one Goal ask once', () async {
    final id = await start(vietnam);
    await retarget(a, id, 25000);
    await retarget(b, id, 30000);
    expect((await a.import(b, Phone.ask)).conflicts, 1);
    expect((await a.conflicts()).single.here.table, 'goals');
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

  test('Saved answers travel, and so does forgetting one', () async {
    final a = Phone('a'), b = Phone('b');
    const answer = LineAnswer(shape: '<>>', total: 0, quantity: 2);
    final here = a.c.read(savedAnswersRepositoryProvider);
    final there = b.c.read(savedAnswersRepositoryProvider);
    await here.rememberLayout('Nile Grill', answer);
    await here.rememberLayout('Nile Grill', answer);
    await here.rememberWording('w', MessageKind.income);
    b.at(1);
    await b.import(a);
    expect((await there.layoutsOf('Nile Grill')).single.matches, 2);
    expect((await there.watchWordings().first)['w']!.kind, MessageKind.income);
    b.at(2);
    await there.forgetAll();
    a.at(3);
    await a.import(b, Phone.ask);
    expect(await a.conflicts(), isEmpty);
    expect(await here.layoutsOf('Nile Grill'), isEmpty);
    expect(await here.watchWordings().first, isEmpty);
  });
}
