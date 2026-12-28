import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/database.dart';
import 'package:qirsh/domain/account.dart';
import 'package:qirsh/domain/budget.dart';
import 'package:qirsh/domain/entry.dart';
import 'package:qirsh/domain/goal.dart';
import 'package:qirsh/domain/installment.dart';
import 'package:qirsh/domain/obligation.dart';

/// The `entries` table as an old version created it: the shared columns, then
/// [columns] for what that version had besides.
String entriesTable(String columns) =>
    'CREATE TABLE entries (id TEXT NOT NULL PRIMARY KEY, '
    'hlc TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0 '
    'CHECK ("deleted" IN (0, 1)), type TEXT NOT NULL, $columns)';

/// The `tags` table as versions 5 to 11 created it.
const tagsTableV5 =
    'CREATE TABLE tags (id TEXT NOT NULL PRIMARY KEY, '
    'hlc TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0 '
    'CHECK ("deleted" IN (0, 1)), name TEXT NOT NULL)';

/// The `app_settings` table as versions 4 to 12 created it.
const appSettingsTableV4To12 =
    'CREATE TABLE app_settings (id TEXT NOT NULL PRIMARY KEY, '
    'hlc TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0 '
    'CHECK ("deleted" IN (0, 1)), default_currency TEXT NOT NULL, '
    'display_currency TEXT NULL)';

/// The `accounts` table as versions 2 to 13 created it (before `last4`).
const accountsTableV2To13 =
    'CREATE TABLE accounts (id TEXT NOT NULL PRIMARY KEY, '
    'hlc TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0 '
    'CHECK ("deleted" IN (0, 1)), type TEXT NOT NULL, '
    'currency TEXT NOT NULL, name TEXT NULL, '
    'opening_balance INTEGER NOT NULL DEFAULT 0, '
    'credit_limit INTEGER NULL, statement_day INTEGER NULL, '
    'due_day INTEGER NULL)';

/// The `recurring_rules` table as versions 10 to 14 created it.
const recurringRulesTableV10To14 =
    'CREATE TABLE recurring_rules (id TEXT NOT NULL PRIMARY KEY, '
    'hlc TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0 '
    'CHECK ("deleted" IN (0, 1)), kind TEXT NOT NULL, '
    'name TEXT NOT NULL, account_id TEXT NOT NULL, '
    'amount INTEGER NOT NULL, currency TEXT NOT NULL, '
    'category_id TEXT NULL, unit TEXT NOT NULL, '
    'every INTEGER NOT NULL DEFAULT 1, start_date TEXT NOT NULL, '
    'estimated INTEGER NOT NULL DEFAULT 0, '
    'remind_days_before INTEGER NULL)';

/// The `entries` table as versions 11 to 15 had it (before
/// `debit_card_id`).
final entriesTableBeforeDebitCard = entriesTable(
  "title TEXT NOT NULL DEFAULT '', description TEXT NULL, "
  "status TEXT NOT NULL DEFAULT 'confirmed', category_id TEXT NULL, "
  'refund_of_entry_id TEXT NULL, paid_date TEXT NOT NULL, '
  'coverage_start TEXT NULL, coverage_end TEXT NULL, coverage_unit TEXT NULL, '
  'day_rate TEXT NULL, day_rate_to TEXT NULL, day_rate_kind TEXT NULL, '
  'recurring_rule_id TEXT NULL, estimated INTEGER NOT NULL DEFAULT 0',
);

/// Just enough of `entries` for a later version to add columns to it.
const laterEntries = 'CREATE TABLE entries (id TEXT NOT NULL PRIMARY KEY)';

void main() {
  test('a version 1 database upgrades and keeps its Cash Wallet', () async {
    // The accounts table as version 1 created it.
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(
            'CREATE TABLE accounts (id TEXT NOT NULL PRIMARY KEY, '
            'hlc TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0 '
            'CHECK ("deleted" IN (0, 1)), type TEXT NOT NULL, '
            'currency TEXT NOT NULL)',
          );
          raw.execute(
            "INSERT INTO accounts (id, hlc, type, currency) "
            "VALUES ('w', 'h', 'cashWallet', 'EGP')",
          );
          // Entries as every earlier version had them.
          raw.execute(
            entriesTable('category_id TEXT NULL, paid_date TEXT NOT NULL'),
          );
          raw.execute(
            'CREATE TABLE app_settings (id TEXT NOT NULL PRIMARY KEY, '
            'hlc TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0 '
            'CHECK ("deleted" IN (0, 1)), default_currency TEXT NOT NULL)',
          );
          raw.execute(
            'CREATE TABLE categories (id TEXT NOT NULL PRIMARY KEY, '
            'hlc TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0 '
            'CHECK ("deleted" IN (0, 1)), built_in TEXT NULL)',
          );
          raw.execute('PRAGMA user_version = 1');
        },
      ),
    );
    addTearDown(db.close);
    final wallet = await db.select(db.accounts).getSingle();
    expect(wallet.type, AccountType.cashWallet);
    expect(wallet.name, isNull);
    expect(wallet.openingBalance, 0);
    expect(wallet.creditLimit, isNull);
    // The new table exists and can be used.
    expect(await db.select(db.debitCards).get(), isEmpty);
  });

  test('a version 2 database upgrades to 3 and keeps its Entries', () async {
    // The entries table as version 2 created it.
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(
            entriesTable('category_id TEXT NULL, paid_date TEXT NOT NULL'),
          );
          raw.execute(
            "INSERT INTO entries (id, hlc, type, paid_date) "
            "VALUES ('e', 'h', 'expense', '2026-12-12')",
          );
          raw.execute(
            'CREATE TABLE app_settings (id TEXT NOT NULL PRIMARY KEY, '
            'hlc TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0 '
            'CHECK ("deleted" IN (0, 1)), default_currency TEXT NOT NULL)',
          );
          raw.execute(
            'CREATE TABLE categories (id TEXT NOT NULL PRIMARY KEY, '
            'hlc TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0 '
            'CHECK ("deleted" IN (0, 1)), built_in TEXT NULL)',
          );
          raw.execute(accountsTableV2To13);
          raw.execute('PRAGMA user_version = 2');
        },
      ),
    );
    addTearDown(db.close);
    final entry = await db.select(db.entries).getSingle();
    expect(entry.type, EntryType.expense);
    expect(entry.refundOfEntryId, isNull);
  });

  test('a version 3 database upgrades to 4 and keeps its Entries', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(
            entriesTable(
              'category_id TEXT NULL, refund_of_entry_id TEXT NULL, paid_date TEXT NOT NULL',
            ),
          );
          raw.execute(
            "INSERT INTO entries (id, hlc, type, paid_date) "
            "VALUES ('e', 'h', 'expense', '2026-12-12')",
          );
          raw.execute(
            'CREATE TABLE app_settings (id TEXT NOT NULL PRIMARY KEY, '
            'hlc TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0 '
            'CHECK ("deleted" IN (0, 1)), default_currency TEXT NOT NULL)',
          );
          raw.execute(
            "INSERT INTO app_settings (id, hlc, default_currency) "
            "VALUES ('s', 'h', 'EGP')",
          );
          raw.execute(
            'CREATE TABLE categories (id TEXT NOT NULL PRIMARY KEY, '
            'hlc TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0 '
            'CHECK ("deleted" IN (0, 1)), built_in TEXT NULL)',
          );
          raw.execute(accountsTableV2To13);
          raw.execute('PRAGMA user_version = 3');
        },
      ),
    );
    addTearDown(db.close);
    final entry = await db.select(db.entries).getSingle();
    expect(entry.type, EntryType.expense);
    expect(entry.dayRate, isNull);
    expect(entry.dayRateTo, isNull);
    expect(entry.dayRateKind, isNull);
    final settings = await db.select(db.appSettings).getSingle();
    expect(settings.defaultCurrency, 'EGP');
    expect(settings.displayCurrency, isNull);
    // The rate cache exists and can be used.
    expect(await db.select(db.cachedRates).get(), isEmpty);
  });

  test('a version 4 database upgrades to 5 and keeps its Categories', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(
            'CREATE TABLE categories (id TEXT NOT NULL PRIMARY KEY, '
            'hlc TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0 '
            'CHECK ("deleted" IN (0, 1)), built_in TEXT NULL)',
          );
          raw.execute(
            "INSERT INTO categories (id, hlc, built_in) "
            "VALUES ('c', 'h', 'food')",
          );
          raw.execute(
            entriesTable('category_id TEXT NULL, paid_date TEXT NOT NULL'),
          );
          raw.execute(appSettingsTableV4To12);
          raw.execute(accountsTableV2To13);
          raw.execute('PRAGMA user_version = 4');
        },
      ),
    );
    addTearDown(db.close);
    final food = await db.select(db.categories).getSingle();
    expect(food.builtIn, 'food');
    expect(food.name, isNull);
    // The new tables exist and can be used.
    expect(await db.select(db.tags).get(), isEmpty);
    expect(await db.select(db.entryTags).get(), isEmpty);
  });

  test('a version 5 database upgrades to 6 and gets Delete Markers', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(
            'CREATE TABLE categories (id TEXT NOT NULL PRIMARY KEY, '
            'hlc TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0 '
            'CHECK ("deleted" IN (0, 1)), built_in TEXT NULL, name TEXT NULL)',
          );
          raw.execute(
            "INSERT INTO categories (id, hlc, built_in) "
            "VALUES ('c', 'h', 'food')",
          );
          raw.execute(
            entriesTable('category_id TEXT NULL, paid_date TEXT NOT NULL'),
          );
          raw.execute(tagsTableV5);
          raw.execute(appSettingsTableV4To12);
          raw.execute(accountsTableV2To13);
          raw.execute('PRAGMA user_version = 5');
        },
      ),
    );
    addTearDown(db.close);
    expect((await db.select(db.categories).getSingle()).builtIn, 'food');
    // The new table exists and can be used.
    expect(await db.select(db.deleteMarkers).get(), isEmpty);
  });

  test('a version 6 database upgrades to 7 and keeps its Entries', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(
            entriesTable(
              'category_id TEXT NULL, refund_of_entry_id TEXT NULL, paid_date TEXT NOT NULL, day_rate TEXT NULL, day_rate_to TEXT NULL, day_rate_kind TEXT NULL',
            ),
          );
          raw.execute(
            "INSERT INTO entries (id, hlc, type, paid_date) "
            "VALUES ('e', 'h', 'expense', '2026-12-12')",
          );
          raw.execute(
            'CREATE TABLE categories (id TEXT NOT NULL PRIMARY KEY, '
            'hlc TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0 '
            'CHECK ("deleted" IN (0, 1)), built_in TEXT NULL, name TEXT NULL)',
          );
          raw.execute(tagsTableV5);
          raw.execute(appSettingsTableV4To12);
          raw.execute(accountsTableV2To13);
          raw.execute('PRAGMA user_version = 6');
        },
      ),
    );
    addTearDown(db.close);
    final entry = await db.select(db.entries).getSingle();
    expect(entry.paidDate, '2026-12-12');
    expect(entry.coverageStart, isNull);
    expect(entry.coverageEnd, isNull);
    expect(entry.coverageUnit, isNull);
  });

  test('a version 7 database upgrades to 8 and keeps its rows', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(
            'CREATE TABLE categories (id TEXT NOT NULL PRIMARY KEY, '
            'hlc TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0 '
            'CHECK ("deleted" IN (0, 1)), built_in TEXT NULL, name TEXT NULL)',
          );
          raw.execute(
            "INSERT INTO categories (id, hlc, built_in) "
            "VALUES ('c', 'h', 'food')",
          );
          raw.execute(
            entriesTable(
              'category_id TEXT NULL, refund_of_entry_id TEXT NULL, paid_date TEXT NOT NULL, day_rate TEXT NULL, day_rate_to TEXT NULL, day_rate_kind TEXT NULL, coverage_start TEXT NULL, coverage_end TEXT NULL, coverage_unit TEXT NULL',
            ),
          );
          raw.execute(
            "INSERT INTO entries (id, hlc, type, category_id, paid_date, "
            "day_rate, day_rate_to, day_rate_kind, coverage_start, "
            "coverage_end, coverage_unit) VALUES ('e', 'h', 'expense', 'c', "
            "'2026-12-12', '54.2', 'EGP', 'fetched', '2026-12-01', "
            "'2026-12-31', 'days')",
          );
          raw.execute(tagsTableV5);
          raw.execute(appSettingsTableV4To12);
          raw.execute(accountsTableV2To13);
          raw.execute('PRAGMA user_version = 7');
        },
      ),
    );
    addTearDown(db.close);
    expect((await db.select(db.categories).getSingle()).builtIn, 'food');
    // An Entry written before the upgrade is still there, whole.
    final entry = await db.select(db.entries).getSingle();
    expect(entry.id, 'e');
    expect(entry.type, EntryType.expense);
    expect(entry.categoryId, 'c');
    expect(entry.paidDate, '2026-12-12');
    expect(entry.dayRate, '54.2');
    expect(entry.coverageStart, '2026-12-01');
    expect(entry.coverageEnd, '2026-12-31');
    // The new table exists and can be used.
    expect(await db.select(db.categoryRules).get(), isEmpty);
    await db
        .into(db.categoryRules)
        .insert(
          CategoryRulesCompanion.insert(
            id: 'r',
            hlc: 'h',
            keyword: 'pho',
            categoryId: 'c',
          ),
        );
    expect((await db.select(db.categoryRules).getSingle()).keyword, 'pho');
  });

  test('a version 8 database upgrades to 9; its Entries are Confirmed', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(
            entriesTable(
              'category_id TEXT NULL, refund_of_entry_id TEXT NULL, paid_date TEXT NOT NULL, day_rate TEXT NULL, day_rate_to TEXT NULL, day_rate_kind TEXT NULL, coverage_start TEXT NULL, coverage_end TEXT NULL, coverage_unit TEXT NULL',
            ),
          );
          raw.execute(
            "INSERT INTO entries (id, hlc, type, paid_date) "
            "VALUES ('e', 'h', 'expense', '2026-12-12')",
          );
          raw.execute(
            'CREATE TABLE categories (id TEXT NOT NULL PRIMARY KEY, '
            'hlc TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0 '
            'CHECK ("deleted" IN (0, 1)), built_in TEXT NULL, name TEXT NULL)',
          );
          raw.execute(tagsTableV5);
          raw.execute(appSettingsTableV4To12);
          raw.execute(accountsTableV2To13);
          raw.execute('PRAGMA user_version = 8');
        },
      ),
    );
    addTearDown(db.close);
    final entry = await db.select(db.entries).getSingle();
    expect(entry.id, 'e');
    expect(entry.status, EntryStatus.confirmed);
  });

  test('a version 9 database upgrades to 10; its Entries are not estimated and '
      'Recurring Rules can be stored', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(
            entriesTable(
              "category_id TEXT NULL, refund_of_entry_id TEXT NULL, paid_date TEXT NOT NULL, day_rate TEXT NULL, day_rate_to TEXT NULL, day_rate_kind TEXT NULL, coverage_start TEXT NULL, coverage_end TEXT NULL, coverage_unit TEXT NULL, status TEXT NOT NULL DEFAULT 'confirmed'",
            ),
          );
          raw.execute(
            "INSERT INTO entries (id, hlc, type, paid_date) "
            "VALUES ('e', 'h', 'expense', '2026-12-12')",
          );
          raw.execute(
            'CREATE TABLE categories (id TEXT NOT NULL PRIMARY KEY, '
            'hlc TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0 '
            'CHECK ("deleted" IN (0, 1)), built_in TEXT NULL, name TEXT NULL)',
          );
          raw.execute(tagsTableV5);
          raw.execute(appSettingsTableV4To12);
          raw.execute(accountsTableV2To13);
          raw.execute('PRAGMA user_version = 9');
        },
      ),
    );
    addTearDown(db.close);
    final entry = await db.select(db.entries).getSingle();
    expect(entry.id, 'e');
    expect(entry.estimated, isFalse);
    expect(entry.recurringRuleId, isNull);
    expect(await db.select(db.recurringRules).get(), isEmpty);
  });

  test('a version 11 database upgrades to 12: Categories and Tags get an order, '
      'no colour or icon, and the rows whose order differs per phone a new '
      'stamp', () async {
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
            "('o', 'h', 'other', NULL), ('f', 'h', 'food', NULL), "
            "('z', 'h', NULL, 'Zoo'), ('b', 'h', NULL, 'books')",
          );
          raw.execute(tagsTableV5);
          raw.execute(
            "INSERT INTO tags (id, hlc, name) VALUES "
            "('tag/work', 'h', 'work'), ('u', 'h', 'Family')",
          );
          raw.execute(appSettingsTableV4To12);
          raw.execute(accountsTableV2To13);
          raw.execute(recurringRulesTableV10To14);
          raw.execute(entriesTableBeforeDebitCard);
          raw.execute('PRAGMA user_version = 11');
        },
      ),
      hlcNode: 'phone',
      clock: () => DateTime.utc(2026, 12, 13, 9),
    );
    addTearDown(db.close);
    final cats = {
      for (final c in await db.select(db.categories).get()) c.id: c,
    };
    // Built-in Categories take their seeded place, with their old stamp.
    expect(cats['f']!.sortOrder, 0);
    expect(cats['o']!.sortOrder, 11);
    expect(cats['f']!.hlc, 'h');
    expect(cats['o']!.hlc, 'h');
    // User Categories follow, by name; their order is this phone's, so it is
    // stamped anew and wins a Merge.
    expect(cats['b']!.sortOrder, 12);
    expect(cats['z']!.sortOrder, 13);
    expect(cats['z']!.hlc, startsWith('2026-12-13T09:00:00.000Z'));
    expect(cats['z']!.hlc, endsWith('-phone'));
    for (final c in cats.values) {
      expect(c.colour, isNull);
      expect(c.icon, isNull);
    }
    final tags = {for (final t in await db.select(db.tags).get()) t.id: t};
    expect(tags['u']!.sortOrder, 0);
    expect(tags['tag/work']!.sortOrder, 1);
    expect(tags['u']!.hlc, endsWith('-phone'));
    expect(tags['u']!.colour, isNull);
    // Existing `tag/<name>` ids stay valid.
    expect(tags['tag/work']!.name, 'work');
  });
  test('the v12 migration gives user Categories and Tags a stamp newer than '
      'any older one, keeps built-in stamps, and orders both by name', () async {
    const old = '2026-12-01T00:00:00.000Z-0000-other';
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
            "('f', '$old', 'food', NULL), ('b', '$old', NULL, 'books'), "
            "('a', '$old', NULL, 'Art')",
          );
          raw.execute(tagsTableV5);
          raw.execute(
            "INSERT INTO tags (id, hlc, name) VALUES "
            "('t1', '$old', 'work'), ('t2', '$old', 'Home')",
          );
          raw.execute(appSettingsTableV4To12);
          raw.execute(accountsTableV2To13);
          raw.execute(recurringRulesTableV10To14);
          raw.execute(entriesTableBeforeDebitCard);
          raw.execute('PRAGMA user_version = 11');
        },
      ),
      hlcNode: 'phone',
      clock: () => DateTime.utc(2026, 12, 13, 9),
    );
    addTearDown(db.close);
    final cats = {
      for (final c in await db.select(db.categories).get()) c.id: c,
    };
    expect(cats['f']!.hlc, old);
    expect(cats['f']!.sortOrder, 0);
    // User Categories come after the 12 built-ins, by name ignoring case.
    expect(cats['a']!.sortOrder, 12);
    expect(cats['b']!.sortOrder, 13);
    for (final id in ['a', 'b']) {
      expect(cats[id]!.hlc.compareTo(old), greaterThan(0));
    }
    // Each row has its own stamp, in order.
    expect(cats['a']!.hlc.compareTo(cats['b']!.hlc), lessThan(0));
    final tags = {for (final t in await db.select(db.tags).get()) t.id: t};
    expect(tags['t2']!.sortOrder, 0);
    expect(tags['t1']!.sortOrder, 1);
    for (final t in tags.values) {
      expect(t.hlc.compareTo(old), greaterThan(0));
    }
    expect(tags['t2']!.hlc.compareTo(tags['t1']!.hlc), lessThan(0));
  });

  test('a version 12 database upgrades to 13: Location-Based Currency is off '
      'and the settings keep their stamp', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(appSettingsTableV4To12);
          raw.execute(
            "INSERT INTO app_settings (id, hlc, default_currency) "
            "VALUES ('s', 'h', 'EGP')",
          );
          raw.execute(accountsTableV2To13);
          raw.execute(recurringRulesTableV10To14);
          raw.execute(entriesTableBeforeDebitCard);
          raw.execute('PRAGMA user_version = 12');
        },
      ),
    );
    addTearDown(db.close);
    final s = await db.select(db.appSettings).getSingle();
    expect(s.locationBasedCurrency, isFalse);
    expect(s.hlc, 'h');
  });
  test('a version 13 database upgrades to 14: a Credit Card gets an empty '
      'last 4 and keeps its details', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(accountsTableV2To13);
          raw.execute(
            "INSERT INTO accounts (id, hlc, type, currency, name, "
            "credit_limit, statement_day, due_day) "
            "VALUES ('c', 'h', 'creditCard', 'EGP', 'Visa', 5000000, 5, 20)",
          );
          raw.execute(recurringRulesTableV10To14);
          raw.execute(entriesTableBeforeDebitCard);
          raw.execute('PRAGMA user_version = 13');
        },
      ),
    );
    addTearDown(db.close);
    final a = await db.select(db.accounts).getSingle();
    expect(a.last4, isNull);
    expect(a.name, 'Visa');
    expect(a.dueDay, 20);
    expect(a.hlc, 'h');
  });
  test('a version 14 database upgrades to 15: a Recurring Rule gets no '
      'edit day and keeps its details', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(accountsTableV2To13);
          raw.execute('ALTER TABLE accounts ADD COLUMN last4 TEXT');
          raw.execute(recurringRulesTableV10To14);
          raw.execute(entriesTableBeforeDebitCard);
          raw.execute(
            "INSERT INTO recurring_rules (id, hlc, kind, name, account_id, "
            "amount, currency, unit, start_date) VALUES ('r', 'h', 'income', "
            "'Salary', 'w', 100, 'EGP', 'months', '2026-12-01')",
          );
          raw.execute('PRAGMA user_version = 14');
        },
      ),
    );
    addTearDown(db.close);
    final r = await db.select(db.recurringRules).getSingle();
    expect(r.editedOn, isNull);
    expect(r.name, 'Salary');
    expect(r.hlc, 'h');
  });
  test('a version 15 database upgrades to 16: an Entry has no Debit Card and '
      'keeps its details', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(accountsTableV2To13);
          raw.execute('ALTER TABLE accounts ADD COLUMN last4 TEXT');
          raw.execute(entriesTableBeforeDebitCard);
          raw.execute(
            "INSERT INTO entries (id, hlc, type, title, paid_date) "
            "VALUES ('e', 'h', 'expense', 'Lunch', '2026-12-12')",
          );
          raw.execute(recurringRulesTableV10To14);
          raw.execute('ALTER TABLE recurring_rules ADD COLUMN edited_on TEXT');
          raw.execute('PRAGMA user_version = 15');
        },
      ),
    );
    addTearDown(db.close);
    final e = await db.select(db.entries).getSingle();
    expect(e.debitCardId, isNull);
    expect(e.title, 'Lunch');
    expect(e.hlc, 'h');
  });

  test('a version 16 database upgrades to 17: its Cash Wallet becomes the '
      'default, and other Accounts are not', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(accountsTableV2To13);
          raw.execute('ALTER TABLE accounts ADD COLUMN last4 TEXT');
          // Every real database has an entries table; later migrations touch it.
          raw.execute(entriesTableBeforeDebitCard);
          raw.execute(
            "INSERT INTO accounts (id, hlc, type, currency) "
            "VALUES ('w', 'h', 'cashWallet', 'EGP')",
          );
          raw.execute(
            "INSERT INTO accounts (id, hlc, type, currency, name) "
            "VALUES ('b', 'h', 'bankAccount', 'EGP', 'CIB')",
          );
          raw.execute('PRAGMA user_version = 16');
        },
      ),
    );
    addTearDown(db.close);
    final rows = await db.select(db.accounts).get();
    expect(rows.firstWhere((a) => a.id == 'w').isDefault, isTrue);
    expect(rows.firstWhere((a) => a.id == 'b').isDefault, isFalse);
  });

  test('a version 17 database upgrades to 18: it gains the Monthly Budget '
      'and Limit tables', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(entriesTableBeforeDebitCard);
          raw.execute('PRAGMA user_version = 17');
        },
      ),
    );
    addTearDown(db.close);
    await db
        .into(db.monthlyBudgets)
        .insert(
          MonthlyBudgetsCompanion.insert(
            id: 'budget/2026-12',
            hlc: 'h',
            month: '2026-12',
            amount: 1200000,
            currency: 'EGP',
          ),
        );
    await db
        .into(db.limits)
        .insert(
          LimitsCompanion.insert(
            id: 'limit/category/food',
            hlc: 'h',
            kind: LimitKind.category,
            targetId: 'food',
            amount: 150000,
            currency: 'EGP',
          ),
        );
    final budget = await db.select(db.monthlyBudgets).getSingle();
    expect(budget.amount, 1200000);
    expect(budget.month, '2026-12');
    final limit = await db.select(db.limits).getSingle();
    expect(limit.kind, LimitKind.category);
    expect(limit.targetId, 'food');
    expect(limit.amount, 150000);
  });

  test('a version 18 database upgrades to 19: it gains Installment Plans, '
      'payments, and the Entry link columns', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(entriesTableBeforeDebitCard);
          raw.execute('PRAGMA user_version = 18');
        },
      ),
    );
    addTearDown(db.close);
    await db
        .into(db.installmentPlans)
        .insert(
          InstallmentPlansCompanion.insert(
            id: 'p',
            hlc: 'h',
            name: 'Laptop',
            principal: 3600000,
            currency: 'EGP',
            rateBp: 1800,
            rateType: FinancingMethod.flat,
            months: 12,
            firstDue: '2026-10-25',
            accountId: 'a',
          ),
        );
    await db
        .into(db.installmentPayments)
        .insert(
          InstallmentPaymentsCompanion.insert(
            id: 'pay',
            hlc: 'h',
            planId: 'p',
            installmentIndex: 0,
            amount: 354000,
            currency: 'EGP',
            paidDate: '2026-10-25',
          ),
        );
    final plan = await db.select(db.installmentPlans).getSingle();
    expect(plan.name, 'Laptop');
    expect(plan.rateType, FinancingMethod.flat);
    final payment = await db.select(db.installmentPayments).getSingle();
    expect(payment.installmentIndex, 0);
    expect(payment.accountId, isNull);
    expect(db.entries.installmentPlanId.name, 'installment_plan_id');
    expect(db.entries.installmentIndex.name, 'installment_index');
  });

  test('a version 19 database upgrades to 20: a plan gains its rate basis, '
      'defaulting to annual', () async {
    // The installment_plans table as version 19 created it (before
    // `rate_basis`).
    const installmentPlansV19 =
        'CREATE TABLE installment_plans (id TEXT NOT NULL PRIMARY KEY, '
        'hlc TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0 '
        'CHECK ("deleted" IN (0, 1)), name TEXT NOT NULL, '
        'principal INTEGER NOT NULL, currency TEXT NOT NULL, '
        'rate_bp INTEGER NOT NULL, rate_type TEXT NOT NULL, '
        'months INTEGER NOT NULL, first_due TEXT NOT NULL, '
        'account_id TEXT NOT NULL) ';
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(entriesTableBeforeDebitCard);
          raw.execute(
            'CREATE TABLE app_settings (id TEXT NOT NULL PRIMARY KEY, '
            'hlc TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0 '
            'CHECK ("deleted" IN (0, 1)), default_currency TEXT NOT NULL, '
            'display_currency TEXT NULL)',
          );
          raw.execute(accountsTableV2To13);
          raw.execute(installmentPlansV19);
          raw.execute(
            'CREATE TABLE installment_payments (id TEXT NOT NULL PRIMARY KEY, '
            'hlc TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0 '
            'CHECK ("deleted" IN (0, 1)), plan_id TEXT NOT NULL, '
            'installment_index INTEGER NOT NULL, amount INTEGER NOT NULL, '
            'currency TEXT NOT NULL, account_id TEXT NULL, '
            'paid_date TEXT NOT NULL, entry_id TEXT NULL)',
          );
          raw.execute(
            "INSERT INTO installment_plans (id, hlc, name, principal, "
            "currency, rate_bp, rate_type, months, first_due, account_id) "
            "VALUES ('p', 'h', 'Laptop', 3600000, 'EGP', 1800, 'flat', 12, "
            "'2026-10-25', 'a')",
          );
          raw.execute('PRAGMA user_version = 19');
        },
      ),
    );
    addTearDown(db.close);
    // A query that reads the new column forces the migration to run.
    final plan = await db.select(db.installmentPlans).getSingle();
    expect(plan.name, 'Laptop');
    expect(plan.rateBp, 1800);
    expect(plan.rateType, FinancingMethod.flat);
    expect(plan.rateBasis, RateBasis.annual);
    expect(db.installmentPlans.rateBasis.name, 'rate_basis');
  });

  test('a version 20 database upgrades to 21: a plan gains the cross-currency '
      'purchase columns', () async {
    // The installment_plans table as version 20 created it (with `rate_basis`
    // but before the purchase columns).
    const installmentPlansV20 =
        'CREATE TABLE installment_plans (id TEXT NOT NULL PRIMARY KEY, '
        'hlc TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0 '
        'CHECK ("deleted" IN (0, 1)), name TEXT NOT NULL, '
        'principal INTEGER NOT NULL, currency TEXT NOT NULL, '
        'rate_bp INTEGER NOT NULL, rate_type TEXT NOT NULL, '
        'rate_basis TEXT NOT NULL DEFAULT \'annual\', '
        'months INTEGER NOT NULL, first_due TEXT NOT NULL, '
        'account_id TEXT NOT NULL) ';
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(entriesTableBeforeDebitCard);
          raw.execute(
            'CREATE TABLE app_settings (id TEXT NOT NULL PRIMARY KEY, '
            'hlc TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0 '
            'CHECK ("deleted" IN (0, 1)), default_currency TEXT NOT NULL, '
            'display_currency TEXT NULL)',
          );
          raw.execute(accountsTableV2To13);
          raw.execute(installmentPlansV20);
          raw.execute(
            'CREATE TABLE installment_payments (id TEXT NOT NULL PRIMARY KEY, '
            'hlc TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0 '
            'CHECK ("deleted" IN (0, 1)), plan_id TEXT NOT NULL, '
            'installment_index INTEGER NOT NULL, amount INTEGER NOT NULL, '
            'currency TEXT NOT NULL, account_id TEXT NULL, '
            'paid_date TEXT NOT NULL, entry_id TEXT NULL)',
          );
          raw.execute(
            "INSERT INTO installment_plans (id, hlc, name, principal, "
            "currency, rate_bp, rate_type, months, first_due, account_id) "
            "VALUES ('p', 'h', 'Laptop', 3600000, 'EGP', 1800, 'flat', 12, "
            "'2026-10-25', 'a')",
          );
          raw.execute('PRAGMA user_version = 20');
        },
      ),
    );
    addTearDown(db.close);
    // A query that reads a new column forces the migration to run.
    final plan = await db.select(db.installmentPlans).getSingle();
    expect(plan.name, 'Laptop');
    expect(plan.purchaseAmount, isNull);
    expect(plan.purchaseCurrency, isNull);
    expect(plan.purchaseDate, isNull);
    expect(plan.exchangeRate, isNull);
    expect(plan.exchangeRateKind, isNull);
    expect(plan.exchangeRateEffectiveDate, isNull);
    expect(plan.exchangeRateRecordedDate, isNull);
    expect(db.installmentPlans.purchaseAmount.name, 'purchase_amount');
    expect(db.installmentPlans.exchangeRate.name, 'exchange_rate');
  });

  test('a version 21 database upgrades to 22: a plan gains its schedule '
      'policy, defaulting to simple', () async {
    // The installment_plans table as version 21 created it (with the purchase
    // columns but before the policy columns).
    const installmentPlansV21 =
        'CREATE TABLE installment_plans (id TEXT NOT NULL PRIMARY KEY, '
        'hlc TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0 '
        'CHECK ("deleted" IN (0, 1)), name TEXT NOT NULL, '
        'principal INTEGER NOT NULL, currency TEXT NOT NULL, '
        'rate_bp INTEGER NOT NULL, rate_type TEXT NOT NULL, '
        'rate_basis TEXT NOT NULL DEFAULT \'annual\', '
        'months INTEGER NOT NULL, first_due TEXT NOT NULL, '
        'account_id TEXT NOT NULL, purchase_amount INTEGER NULL, '
        'purchase_currency TEXT NULL, purchase_date TEXT NULL, '
        'exchange_rate TEXT NULL, exchange_rate_kind TEXT NULL, '
        'exchange_rate_effective_date TEXT NULL, '
        'exchange_rate_recorded_date TEXT NULL) ';
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(entriesTableBeforeDebitCard);
          raw.execute(
            'CREATE TABLE app_settings (id TEXT NOT NULL PRIMARY KEY, '
            'hlc TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0 '
            'CHECK ("deleted" IN (0, 1)), default_currency TEXT NOT NULL, '
            'display_currency TEXT NULL)',
          );
          raw.execute(accountsTableV2To13);
          raw.execute(installmentPlansV21);
          raw.execute(
            'CREATE TABLE installment_payments (id TEXT NOT NULL PRIMARY KEY, '
            'hlc TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0 '
            'CHECK ("deleted" IN (0, 1)), plan_id TEXT NOT NULL, '
            'installment_index INTEGER NOT NULL, amount INTEGER NOT NULL, '
            'currency TEXT NOT NULL, account_id TEXT NULL, '
            'paid_date TEXT NOT NULL, entry_id TEXT NULL)',
          );
          raw.execute(
            "INSERT INTO installment_plans (id, hlc, name, principal, "
            "currency, rate_bp, rate_type, months, first_due, account_id) "
            "VALUES ('p', 'h', 'Laptop', 3600000, 'EGP', 1800, 'flat', 12, "
            "'2026-10-25', 'a')",
          );
          raw.execute('PRAGMA user_version = 21');
        },
      ),
    );
    addTearDown(db.close);
    final plan = await db.select(db.installmentPlans).getSingle();
    expect(plan.name, 'Laptop');
    expect(plan.policyKind, SchedulePolicyKind.simple);
    expect(plan.requestDate, isNull);
    expect(plan.graceDaysPrincipal, 0);
    expect(plan.graceDaysCommission, 0);
    expect(db.installmentPlans.policyKind.name, 'policy_kind');
  });

  test('a version 27 database upgrades to 29: a Trip has not been ended, and '
      'may lose its last day and Trip Budget', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(laterEntries);
          raw.execute(
            'CREATE TABLE trips (id TEXT NOT NULL PRIMARY KEY, '
            'hlc TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0 '
            'CHECK ("deleted" IN (0, 1)), name TEXT NOT NULL, '
            'start_date TEXT NOT NULL, end_date TEXT NOT NULL, '
            'amount INTEGER NOT NULL, currency TEXT NOT NULL, '
            'currencies TEXT NOT NULL)',
          );
          raw.execute(
            "INSERT INTO trips VALUES ('t', "
            "'2026-12-01T09:00:00.000Z-0000-a', 0, 'Vietnam', '2026-12-10', "
            "'2026-12-20', 150000, 'USD', 'VND')",
          );
          raw.userVersion = 27;
        },
      ),
    );
    addTearDown(db.close);
    final trip = await db.select(db.trips).getSingle();
    expect(trip.name, 'Vietnam');
    expect(trip.endedOn, isNull);
    expect((trip.endDate, trip.amount), ('2026-12-20', 150000));
    expect(trip.dailyAmount, isNull);
    await db
        .update(db.trips)
        .write(
          const TripsCompanion(
            endDate: Value(null),
            amount: Value(null),
            dailyAmount: Value(4000),
          ),
        );
    expect((await db.select(db.trips).getSingle()).endDate, isNull);
  });

  test('a version 29 database upgrades to 30: it can keep Goals', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(laterEntries);
          raw.execute(accountsTableV2To13);
          raw.userVersion = 29;
        },
      ),
    );
    addTearDown(db.close);
    expect(await db.select(db.goals).get(), isEmpty);
  });

  test('a version 30 database upgrades to 37 with its Goals', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(laterEntries);
          raw.execute(accountsTableV2To13);
          raw.execute(
            'CREATE TABLE goals (id TEXT NOT NULL PRIMARY KEY, '
            'hlc TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0 '
            'CHECK ("deleted" IN (0, 1)), account_id TEXT NOT NULL, '
            'parent_id TEXT, target INTEGER NOT NULL, affordable INTEGER, '
            'currency TEXT NOT NULL, target_date TEXT NOT NULL)',
          );
          raw.execute(
            "INSERT INTO goals VALUES ('g', "
            "'2026-12-22T09:00:00.000Z-0000-a', 0, 'a', NULL, 2000000, "
            "150000, 'EGP', '2027-03-22')",
          );
          raw.userVersion = 30;
        },
      ),
    );
    addTearDown(db.close);
    final goal = await db.select(db.goals).getSingle();
    expect((goal.target, goal.affordable), (2000000, 150000));
    expect((goal.targetDate, goal.every), ('2027-03-22', null));
    expect((goal.startedOn, goal.closedOn), (null, null));
    expect((goal.reached, goal.forTrip, goal.tripId), (false, false, null));
    await db
        .update(db.goals)
        .write(const GoalsCompanion(targetDate: Value(null)));
    expect((await db.select(db.goals).getSingle()).targetDate, isNull);
  });

  test('a version 31 database upgrades to 39 with its Past Goals', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(laterEntries);
          raw.execute(accountsTableV2To13);
          raw.execute(
            'CREATE TABLE goals (id TEXT NOT NULL PRIMARY KEY, '
            'hlc TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0 '
            'CHECK ("deleted" IN (0, 1)), account_id TEXT NOT NULL, '
            'parent_id TEXT, target INTEGER NOT NULL, affordable INTEGER, '
            'currency TEXT NOT NULL, target_date TEXT, every TEXT, '
            'started_on TEXT, closed_on TEXT)',
          );
          raw.execute(
            "INSERT INTO goals VALUES ('g', "
            "'2026-12-22T09:00:00.000Z-0000-a', 0, 'a', NULL, 50000, "
            "NULL, 'EGP', NULL, 'week', '2026-12-01', '2026-12-20')",
          );
          raw.userVersion = 31;
        },
      ),
    );
    addTearDown(db.close);
    final goal = await db.select(db.goals).getSingle();
    expect((goal.every, goal.closedOn), (GoalEvery.week, '2026-12-20'));
    expect((goal.reached, goal.usedByEntryId), (false, null));
    expect(goal.notes, isTrue);
    expect(await db.select(db.people).get(), isEmpty);
    expect(await db.select(db.billDrafts).get(), isEmpty);
    expect(await db.select(db.reviewItems).get(), isEmpty);
    expect(await db.select(db.readingJobs).get(), isEmpty);
    expect((goal.forTrip, goal.tripId, goal.askedTripId), (false, null, null));
  });

  test('a version 37 database upgrades to 39 with what waits in it', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(laterEntries);
          raw.execute(accountsTableV2To13);
          raw.execute(
            'CREATE TABLE review_items (id TEXT NOT NULL PRIMARY KEY, '
            'reason TEXT NOT NULL, kind TEXT, amount INTEGER, currency TEXT, '
            'account_id TEXT, day TEXT NOT NULL, local_time TEXT, '
            'time_zone TEXT)',
          );
          raw.execute(
            "INSERT INTO review_items (id, reason, amount, currency, day) "
            "VALUES ('r', 'kind', 5000, 'EGP', '2026-12-20')",
          );
          raw.execute(
            'CREATE TABLE reading_jobs (id TEXT NOT NULL PRIMARY KEY, '
            'photo BLOB NOT NULL, state TEXT NOT NULL, '
            'tries INTEGER NOT NULL DEFAULT 0, created_at INTEGER NOT NULL, '
            'title TEXT, description TEXT, amount INTEGER, currency TEXT, '
            'day TEXT, local_time TEXT, time_zone TEXT)',
          );
          raw.execute(
            "INSERT INTO reading_jobs (id, photo, state, created_at) "
            "VALUES ('j', x'01', 'waiting', 0)",
          );
          raw.userVersion = 37;
        },
      ),
    );
    addTearDown(db.close);
    final item = await db.select(db.reviewItems).getSingle();
    expect((item.amount, item.message, item.tries), (5000, null, 0));
    expect(item.wording, isNull);
    expect(await db.select(db.receiptLayouts).get(), isEmpty);
    expect(await db.select(db.bankWordings).get(), isEmpty);
    expect(await db.select(db.wordingEntries).get(), isEmpty);
    expect((await db.select(db.readingJobs).getSingle()).otherAmount, isNull);
  });

  test('a version 36 database upgrades to 39 with what waits in it', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(laterEntries);
          raw.execute(accountsTableV2To13);
          raw.execute(
            'CREATE TABLE review_items (id TEXT NOT NULL PRIMARY KEY, '
            'reason TEXT NOT NULL, kind TEXT, amount INTEGER, currency TEXT, '
            'account_id TEXT, day TEXT NOT NULL, local_time TEXT, '
            'time_zone TEXT)',
          );
          raw.execute(
            "INSERT INTO review_items (id, reason, amount, currency, day) "
            "VALUES ('r', 'kind', 5000, 'EGP', '2026-12-20')",
          );
          raw.userVersion = 36;
        },
      ),
    );
    addTearDown(db.close);
    final item = await db.select(db.reviewItems).getSingle();
    expect((item.amount, item.message, item.tries), (5000, null, 0));
    expect(item.wording, isNull);
    expect(await db.select(db.receiptLayouts).get(), isEmpty);
    expect(await db.select(db.bankWordings).get(), isEmpty);
    expect(await db.select(db.wordingEntries).get(), isEmpty);
    expect(await db.select(db.readingJobs).get(), isEmpty);
  });

  test('a version 28 database upgrades to 29 with its ended Trips', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(laterEntries);
          raw.execute(
            'CREATE TABLE trips (id TEXT NOT NULL PRIMARY KEY, '
            'hlc TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0 '
            'CHECK ("deleted" IN (0, 1)), name TEXT NOT NULL, '
            'start_date TEXT NOT NULL, end_date TEXT NOT NULL, '
            'amount INTEGER NOT NULL, currency TEXT NOT NULL, '
            'currencies TEXT NOT NULL, ended_on TEXT NULL)',
          );
          raw.execute(
            "INSERT INTO trips VALUES ('t', "
            "'2026-12-01T09:00:00.000Z-0000-a', 0, 'Vietnam', '2026-12-10', "
            "'2026-12-20', 150000, 'USD', 'VND,USD', '2026-12-18')",
          );
          raw.userVersion = 28;
        },
      ),
    );
    addTearDown(db.close);
    final trip = await db.select(db.trips).getSingle();
    expect(trip.endedOn, '2026-12-18');
    expect((trip.currencies, trip.amount), ('VND,USD', 150000));
    expect(trip.dailyAmount, isNull);
  });

  test('a version 24 database upgrades to 28: an Entry has no original '
      'amount, Local Time or Trip', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(entriesTableBeforeDebitCard);
          for (final column in [
            'debit_card_id TEXT NULL',
            'installment_plan_id TEXT NULL',
            'installment_index INTEGER NULL',
          ]) {
            raw.execute('ALTER TABLE entries ADD COLUMN $column');
          }
          raw.execute(
            'INSERT INTO entries (id, hlc, type, title, paid_date) '
            "VALUES ('e', '2026-12-01T09:00:00.000Z-0000-a', 'expense', "
            "'Dinner', '2026-12-01')",
          );
          raw.userVersion = 24;
        },
      ),
    );
    addTearDown(db.close);
    final e = await db.select(db.entries).getSingle();
    expect(e.title, 'Dinner');
    expect(
      [
        e.originalAmount,
        e.originalCurrency,
        e.originalRate,
        e.originalRateKind,
        e.localTime,
        e.timeZone,
        e.tripId,
      ],
      everyElement(isNull),
    );
    expect(e.oneOff, isFalse);
    expect(await db.select(db.trips).get(), isEmpty);
  });

  test('a version 23 database upgrades to 24: it gains what a Merge '
      'keeps', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(entriesTableBeforeDebitCard);
          raw.userVersion = 23;
        },
      ),
    );
    addTearDown(db.close);
    expect(await db.select(db.mergeSeen).get(), isEmpty);
    expect(await db.select(db.mergeConflicts).get(), isEmpty);
  });

  test('a version 22 database upgrades to 23: it gains the fee tables', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(entriesTableBeforeDebitCard);
          raw.execute(
            'CREATE TABLE app_settings (id TEXT NOT NULL PRIMARY KEY, '
            'hlc TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0 '
            'CHECK ("deleted" IN (0, 1)), default_currency TEXT NOT NULL, '
            'display_currency TEXT NULL)',
          );
          raw.execute(accountsTableV2To13);
          raw.execute(
            'CREATE TABLE installment_plans (id TEXT NOT NULL PRIMARY KEY, '
            'hlc TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0 '
            'CHECK ("deleted" IN (0, 1)), name TEXT NOT NULL, '
            'principal INTEGER NOT NULL, currency TEXT NOT NULL, '
            'rate_bp INTEGER NOT NULL, rate_type TEXT NOT NULL, '
            'rate_basis TEXT NOT NULL DEFAULT \'annual\', '
            'months INTEGER NOT NULL, first_due TEXT NOT NULL, '
            'account_id TEXT NOT NULL, purchase_amount INTEGER NULL, '
            'purchase_currency TEXT NULL, purchase_date TEXT NULL, '
            'exchange_rate TEXT NULL, exchange_rate_kind TEXT NULL, '
            'exchange_rate_effective_date TEXT NULL, '
            'exchange_rate_recorded_date TEXT NULL, '
            'policy_kind TEXT NOT NULL DEFAULT \'simple\', '
            'request_date TEXT NULL, grace_days_principal INTEGER NOT NULL '
            'DEFAULT 0, grace_days_commission INTEGER NOT NULL DEFAULT 0) ',
          );
          raw.execute(
            'CREATE TABLE installment_payments (id TEXT NOT NULL PRIMARY KEY, '
            'hlc TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0 '
            'CHECK ("deleted" IN (0, 1)), plan_id TEXT NOT NULL, '
            'installment_index INTEGER NOT NULL, amount INTEGER NOT NULL, '
            'currency TEXT NOT NULL, account_id TEXT NULL, '
            'paid_date TEXT NOT NULL, entry_id TEXT NULL)',
          );
          raw.execute('PRAGMA user_version = 22');
        },
      ),
    );
    addTearDown(db.close);
    // A query on a new table forces the migration to run.
    expect(await db.select(db.installmentFees).get(), isEmpty);
    expect(await db.select(db.installmentFeePayments).get(), isEmpty);
    expect(db.installmentFees.planId.name, 'plan_id');
    expect(db.installmentFeePayments.feeId.name, 'fee_id');
  });
}
