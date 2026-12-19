import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/database.dart';
import 'package:qirsh/data/entries_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry.dart';
import 'package:qirsh/domain/entry_item.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/recurrence.dart';
import 'package:qirsh/domain/recurring_rule.dart';
import 'package:qirsh/features/entries/entries_providers.dart';
import 'package:qirsh/features/inbox/inbox_providers.dart';

import '../helpers.dart';
import 'migration_test.dart'
    show
        accountsTableV2To13,
        appSettingsTableV4To12,
        entriesTable,
        recurringRulesTableV10To14,
        tagsTableV5;

Money egp(int minor) => Money(minor, 'EGP');

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late ProviderContainer c;
  late String wallet, food;
  final day = CalendarDay(2026, 12, 12);

  setUp(() async {
    c = makeContainer();
    await c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP');
    wallet = AccountsRepository.cashWalletId('EGP');
    food = (await latest(c, categoriesProvider.future)).first.id;
  });

  EntriesRepository repo() => c.read(entriesRepositoryProvider);
  Future<List<EntryItem>> items() => latest(c, entryItemsProvider.future);

  test('an Entry keeps its Title and Description', () async {
    await repo().logExpense(
      title: '  Coffee with Sam ',
      description: 'Flat white',
      accountId: wallet,
      amount: egp(8500),
      categoryId: food,
      paidDate: day,
    );
    final e = (await items()).single;
    expect(e.title, 'Coffee with Sam');
    expect(e.description, 'Flat white');
  });

  test('a blank Description is no Description', () async {
    await repo().logIncome(
      title: 'Salary',
      description: '   ',
      accountId: wallet,
      amount: egp(100),
      paidDate: day,
    );
    expect((await items()).single.description, isNull);
  });

  test('an empty Title is refused by every way of making an Entry', () async {
    final r = repo();
    final saved = <Future<Object?> Function()>[
      () => r.logExpense(
        title: ' ',
        accountId: wallet,
        amount: egp(1),
        categoryId: food,
        paidDate: day,
      ),
      () => r.logIncome(
        title: '',
        accountId: wallet,
        amount: egp(1),
        paidDate: day,
      ),
      () => r.logRefund(
        title: '',
        accountId: wallet,
        amount: egp(1),
        paidDate: day,
        categoryId: food,
      ),
      () => r.logTransfer(
        title: '',
        fromAccountId: wallet,
        toAccountId: null,
        amount: egp(1),
        paidDate: day,
      ),
      () => r.logPendingExpense(
        title: '',
        accountId: wallet,
        amount: egp(1),
        categoryId: food,
        paidDate: day,
      ),
      () => r.logPendingOccurrence(
        title: '',
        id: 'x',
        ruleId: 'r',
        type: EntryType.expense,
        accountId: wallet,
        amount: egp(1),
        paidDate: day,
        categoryId: food,
      ),
    ];
    for (final save in saved) {
      expect(save, throwsArgumentError);
    }
    expect(await items(), isEmpty);
  });

  test('an Exchange needs a Title; its Fee is titled by default', () async {
    final usd = AccountsRepository.cashWalletId('USD');
    Future<String> exchange({String? feeTitle}) => repo().logExchange(
      title: 'Airport booth',
      feeTitle: feeTitle,
      fromAccountId: wallet,
      toAccountId: usd,
      sent: egp(5420),
      received: Money(100, 'USD'),
      paidDate: day,
      fee: egp(100),
    );
    await c.read(accountsRepositoryProvider).ensureCashWallet('USD');
    await exchange();
    expect((await items()).map((e) => e.title).toSet(), {
      'Airport booth',
      'Fee',
    });
    await exchange(feeTitle: 'Rusum');
    expect((await items()).map((e) => e.title), contains('Rusum'));
  });

  test('an edit changes Title and Description and stamps a new HLC', () async {
    final id = await repo().logExpense(
      title: 'Lunch',
      accountId: wallet,
      amount: egp(100),
      categoryId: food,
      paidDate: day,
    );
    Future<Entry> row() =>
        (c.read(databaseProvider).select(c.read(databaseProvider).entries)
              ..where((e) => e.id.equals(id)))
            .getSingle();
    final before = (await row()).hlc;
    await repo().update(id, title: 'Team lunch', description: 'Birthday');
    final after = await row();
    expect(after.hlc.compareTo(before), greaterThan(0));
    expect(after.title, 'Team lunch');
    expect(after.description, 'Birthday');
    // An empty Description removes it; no Title leaves the Title alone.
    await repo().update(id, description: '');
    expect((await row()).description, isNull);
    expect((await row()).title, 'Team lunch');
    expect(repo().update(id, title: '  '), throwsArgumentError);
  });

  test('a Recurring occurrence is titled with its rule name', () async {
    final rules = c.read(recurringRepositoryProvider);
    await rules.add(
      RecurringRule.draft(
        kind: EntryType.expense,
        name: 'Rent',
        accountId: wallet,
        amount: egp(500000),
        categoryId: food,
        recurrence: const Recurrence(RecurrenceUnit.months, 1),
        start: day,
      ),
    );
    await rules.generateDue(day);
    final pending = await latest(c, pendingEntriesProvider.future);
    expect(pending.single.title, 'Rent');
  });

  test('a version 10 database upgrades to 11; its Entries get a Title', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(
            'CREATE TABLE categories (id TEXT NOT NULL PRIMARY KEY, '
            'hlc TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0 '
            'CHECK ("deleted" IN (0, 1)), built_in TEXT NULL, name TEXT NULL)',
          );
          raw.execute(
            "INSERT INTO categories (id, hlc, built_in, name) VALUES "
            "('food', 'h', 'food', NULL), ('bills', 'h', 'bills_utilities', NULL), "
            "('mine', 'h', NULL, 'Pets')",
          );
          raw.execute(
            entriesTable(
              "category_id TEXT NULL, refund_of_entry_id TEXT NULL, paid_date TEXT NOT NULL, day_rate TEXT NULL, day_rate_to TEXT NULL, day_rate_kind TEXT NULL, coverage_start TEXT NULL, coverage_end TEXT NULL, coverage_unit TEXT NULL, status TEXT NOT NULL DEFAULT 'confirmed', recurring_rule_id TEXT NULL, estimated INTEGER NOT NULL DEFAULT 0",
            ),
          );
          raw.execute(
            "INSERT INTO entries (id, hlc, type, category_id, paid_date) VALUES "
            "('a', 'h', 'expense', 'food', '2026-12-12'), "
            "('b', 'h', 'expense', 'bills', '2026-12-12'), "
            "('c', 'h', 'expense', 'mine', '2026-12-12'), "
            "('d', 'h', 'income', NULL, '2026-12-12'), "
            "('e', 'h', 'cardPayment', NULL, '2026-12-12'), "
            "('f', 'h', 'exchange', NULL, '2026-12-12')",
          );
          raw.execute(tagsTableV5);
          raw.execute(appSettingsTableV4To12);
          raw.execute(accountsTableV2To13);
          raw.execute(recurringRulesTableV10To14);
          raw.execute('PRAGMA user_version = 10');
        },
      ),
    );
    addTearDown(db.close);
    final rows = {for (final e in await db.select(db.entries).get()) e.id: e};
    expect(
      {for (final e in rows.values) e.id: e.title},
      {
        'a': 'Food',
        'b': 'Bills & utilities',
        'c': 'Pets',
        'd': 'Income',
        'e': 'Card Payment',
        'f': 'Exchange',
      },
    );
    expect(rows['a']!.description, isNull);
  });

  group('the v10 to v11 migration and sync (ADR 0027)', () {
    const old = '2026-12-01T00:00:00.000Z-0000-phone';
    final now = DateTime.utc(2026, 12, 13, 8);
    final fresh = '${now.toIso8601String()}-0000-nodeA';

    // Entries 1-9 per [entries]: id, type, category id; all stamped [old].
    Future<Map<String, Entry>> migrate(
      List<String> categories,
      List<(String, String, String?)> entries,
    ) async {
      final db = AppDatabase(
        NativeDatabase.memory(
          setup: (raw) {
            raw.execute(
              'CREATE TABLE categories (id TEXT NOT NULL PRIMARY KEY, '
              'hlc TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0 '
              'CHECK ("deleted" IN (0, 1)), built_in TEXT NULL, name TEXT NULL)',
            );
            for (final row in categories) {
              raw.execute(
                'INSERT INTO categories (id, hlc, built_in, name) '
                "VALUES ($row)",
              );
            }
            raw.execute(
              entriesTable(
                "category_id TEXT NULL, refund_of_entry_id TEXT NULL, paid_date TEXT NOT NULL, day_rate TEXT NULL, day_rate_to TEXT NULL, day_rate_kind TEXT NULL, coverage_start TEXT NULL, coverage_end TEXT NULL, coverage_unit TEXT NULL, status TEXT NOT NULL DEFAULT 'confirmed', recurring_rule_id TEXT NULL, estimated INTEGER NOT NULL DEFAULT 0",
              ),
            );
            for (final (id, type, cat) in entries) {
              raw.execute(
                'INSERT INTO entries (id, hlc, type, category_id, paid_date) '
                "VALUES ('$id', '$old', '$type', "
                "${cat == null ? 'NULL' : "'$cat'"}, '2026-12-12')",
              );
            }
            raw.execute(tagsTableV5);
            raw.execute(appSettingsTableV4To12);
            raw.execute(accountsTableV2To13);
            raw.execute(recurringRulesTableV10To14);
            raw.execute('PRAGMA user_version = 10');
          },
        ),
        hlcNode: 'nodeA',
        clock: () => now,
      );
      addTearDown(db.close);
      return {for (final e in await db.select(db.entries).get()) e.id: e};
    }

    test('a user Category name gets a fresh stamp; fixed English text keeps '
        'the old one', () async {
      final rows = await migrate(
        ["'food', 'h', 'food', NULL", "'mine', 'h', NULL, 'Pets'"],
        [
          ('a', 'expense', 'food'),
          ('b', 'expense', 'mine'),
          ('c', 'income', null),
        ],
      );
      expect(rows['a']!.title, 'Food');
      expect(rows['a']!.hlc, old);
      expect(rows['c']!.title, 'Income');
      expect(rows['c']!.hlc, old);
      expect(rows['b']!.title, 'Pets');
      expect(rows['b']!.hlc, fresh);
      expect(rows['b']!.hlc.compareTo(old), greaterThan(0));
    });

    test('each rewritten Entry gets its own stamp', () async {
      final rows = await migrate(
        ["'mine', 'h', NULL, 'Pets'"],
        [('a', 'expense', 'mine'), ('b', 'expense', 'mine')],
      );
      expect({rows['a']!.hlc, rows['b']!.hlc}, hasLength(2));
    });

    test('a missing, unnamed or blank-named Category falls back to the type '
        'and keeps the old stamp', () async {
      final rows = await migrate(
        ["'blank', 'h', NULL, '   '", "'unnamed', 'h', NULL, NULL"],
        [
          ('a', 'expense', 'gone'),
          ('b', 'expense', 'blank'),
          ('c', 'expense', 'unnamed'),
          ('d', 'cardPayment', null),
        ],
      );
      expect(
        {for (final e in rows.values) e.id: (e.title, e.hlc)},
        {
          'a': ('Expense', old),
          'b': ('Expense', old),
          'c': ('Expense', old),
          'd': ('Card Payment', old),
        },
      );
    });
  });
}
