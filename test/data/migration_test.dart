import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/database.dart';
import 'package:qirsh/domain/account.dart';
import 'package:qirsh/domain/entry.dart';

/// The `entries` table as an old version created it: the shared columns, then
/// [columns] for what that version had besides.
String entriesTable(String columns) =>
    'CREATE TABLE entries (id TEXT NOT NULL PRIMARY KEY, '
    'hlc TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0 '
    'CHECK ("deleted" IN (0, 1)), type TEXT NOT NULL, $columns)';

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
}
