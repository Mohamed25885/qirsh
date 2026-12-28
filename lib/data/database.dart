import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:sqlite3/sqlite3.dart';

import '../domain/account.dart';
import '../domain/budget.dart';
import '../domain/coverage.dart';
import '../domain/entry.dart';
import '../domain/goal.dart';
import '../domain/hlc.dart';
import '../domain/installment.dart';
import '../domain/installment_fee.dart';
import '../domain/message_reader.dart';
import '../domain/obligation.dart';
import '../domain/receipt_reading.dart';
import '../domain/rate.dart';
import '../domain/recurrence.dart';
import 'tables.dart';

part 'database.g.dart';

@DriftDatabase(
  tables: [
    AppSettings,
    Accounts,
    MonthlyBudgets,
    Limits,
    Trips,
    Goals,
    DebitCards,
    Categories,
    CategoryRules,
    Tags,
    EntryTags,
    Entries,
    RecurringRules,
    InstallmentPlans,
    InstallmentPayments,
    InstallmentFees,
    InstallmentFeePayments,
    Legs,
    DeleteMarkers,
    CachedRates,
    MergeSeen,
    MergeConflicts,
    People,
    BillDrafts,
    ReviewItems,
    ReadingJobs,
    ReceiptLayouts,
    BankWordings,
    WordingEntries,
  ],
)
class AppDatabase extends _$AppDatabase {
  /// [hlcNode] and [clock] stamp the rows a migration rewrites (ADR 0027).
  AppDatabase(
    super.e, {
    this._hlcNode = 'migration',
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final String _hlcNode;
  final DateTime Function() _clock;

  /// Opens the SQLCipher database in [file], or in memory when [file] is null
  /// (tests). [key] is 32 bytes as 64 hex characters (ADR 0008).
  factory AppDatabase.encrypted({
    required String key,
    File? file,
    String hlcNode = 'migration',
  }) {
    if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(key)) {
      throw ArgumentError.value('<redacted>', 'key', 'Expected 64 hex chars');
    }
    void setup(Database db) {
      // A build without SQLCipher ignores PRAGMA key and would write
      // plaintext, so refuse to run on one.
      if (db.select('PRAGMA cipher_version').isEmpty) {
        throw StateError('SQLCipher is not available');
      }
      db.execute("PRAGMA key = \"x'$key'\"");
      // Fails here, not on first use, when the key is wrong.
      db.select('SELECT count(*) FROM sqlite_master');
      db.execute('PRAGMA foreign_keys = ON');
    }

    return AppDatabase(
      file == null
          ? NativeDatabase.memory(setup: setup)
          : NativeDatabase.createInBackground(file, setup: setup),
      hlcNode: hlcNode,
    );
  }

  /// Tells every open screen to read again, after rows were written with plain
  /// SQL.
  void notifyAll() =>
      notifyUpdates({for (final t in allTables) TableUpdate.onTable(t)});

  @override
  int get schemaVersion => 39;

  /// Gives each Entry saved before Titles existed its Category's name, else
  /// its type's. A built-in Category's or a type's name is fixed English text,
  /// so every phone derives the same one and the old stamp stays. A user
  /// Category's name can differ between phones, so those Entries get a fresh
  /// stamp and the newest migration wins a Merge (ADR 0027).
  Future<void> _titleOldEntries() async {
    final clock = HlcClock(node: _hlcNode, now: _clock);
    final named = await customSelect(
      'SELECT id, built_in, name FROM categories',
    ).get();
    for (final r in named) {
      final builtIn = r.read<String?>('built_in');
      final id = r.read<String>('id');
      if (builtIn != null) {
        final title = legacyCategoryTitles[builtIn];
        if (title == null) continue;
        await customStatement(
          "UPDATE entries SET title = ? WHERE title = '' AND category_id = ?",
          [title, id],
        );
        continue;
      }
      final name = r.read<String?>('name')?.trim();
      if (name == null || name.isEmpty) continue;
      final ids = await customSelect(
        "SELECT id FROM entries WHERE title = '' AND category_id = ?",
        variables: [Variable<String>(id)],
      ).get();
      for (final e in ids) {
        await customStatement(
          'UPDATE entries SET title = ?, hlc = ? WHERE id = ?',
          [name, clock.stamp(), e.read<String>('id')],
        );
      }
    }
    for (final t in EntryType.values) {
      await customStatement(
        "UPDATE entries SET title = ? WHERE title = '' AND type = ?",
        [legacyTypeTitles[t], t.name],
      );
    }
  }

  /// Gives the Categories and Tags saved before the manage screens an order:
  /// the built-in Categories their seeded place (the same on every phone, so
  /// the old stamp stays), then the user's Categories and the Tags by name.
  /// That order is this phone's own, so those rows get a fresh stamp and the
  /// newest migration wins a Merge (ADR 0018).
  Future<void> _orderCategoriesAndTags() async {
    final clock = HlcClock(node: _hlcNode, now: _clock);
    for (var i = 0; i < builtInCategories.length; i++) {
      await customStatement(
        'UPDATE categories SET sort_order = ? WHERE built_in = ?',
        [i, builtInCategories[i]],
      );
    }
    final users = await customSelect(
      'SELECT id FROM categories WHERE built_in IS NULL '
      'ORDER BY lower(name), id',
    ).get();
    for (final (i, r) in users.indexed) {
      await customStatement(
        'UPDATE categories SET sort_order = ?, hlc = ? WHERE id = ?',
        [builtInCategories.length + i, clock.stamp(), r.read<String>('id')],
      );
    }
    final tagRows = await customSelect(
      'SELECT id FROM tags ORDER BY lower(name), id',
    ).get();
    for (final (i, r) in tagRows.indexed) {
      await customStatement(
        'UPDATE tags SET sort_order = ?, hlc = ? WHERE id = ?',
        [i, clock.stamp(), r.read<String>('id')],
      );
    }
  }

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      // v2 (ADR 0015): Account details and Debit Cards.
      if (from < 2) {
        await m.addColumn(accounts, accounts.name);
        await m.addColumn(accounts, accounts.openingBalance);
        await m.addColumn(accounts, accounts.creditLimit);
        await m.addColumn(accounts, accounts.statementDay);
        await m.addColumn(accounts, accounts.dueDay);
        await m.createTable(debitCards);
      }
      // v3 (ADR 0016): a Refund can link to its Expense.
      if (from < 3) await m.addColumn(entries, entries.refundOfEntryId);
      // v4 (ADR 0017): the Day's Rate on each Entry, the Display Currency, and
      // the rate cache.
      if (from < 4) {
        await m.addColumn(entries, entries.dayRate);
        await m.addColumn(entries, entries.dayRateTo);
        await m.addColumn(entries, entries.dayRateKind);
        await m.addColumn(appSettings, appSettings.displayCurrency);
        await m.createTable(cachedRates);
      }
      // v5 (ADR 0018): user Categories have a name; Tags and their links.
      if (from < 5) {
        await m.addColumn(categories, categories.name);
        await m.createTable(tags);
        await m.createTable(entryTags);
      }
      // v6 (ADR 0019): a purged Entry leaves a bare Delete Marker.
      if (from < 6) await m.createTable(deleteMarkers);
      // v7 (ADR 0020): an Expense's Coverage.
      if (from < 7) {
        await m.addColumn(entries, entries.coverageStart);
        await m.addColumn(entries, entries.coverageEnd);
        await m.addColumn(entries, entries.coverageUnit);
      }
      // v8 (ADR 0021): what quick entry learned from Category corrections.
      if (from < 8) await m.createTable(categoryRules);
      // v9 (ADR 0022): Entries are Confirmed or Pending; every old one is
      // Confirmed.
      if (from < 9) await m.addColumn(entries, entries.status);
      // v10 (ADR 0023): Recurring Rules, and which rule made an Entry and
      // whether its amount is an estimate.
      if (from < 10) {
        await m.addColumn(entries, entries.recurringRuleId);
        await m.addColumn(entries, entries.estimated);
        await m.createTable(recurringRules);
      }
      // v11 (ADR 0027): every Entry has a Title and may have a Description.
      if (from < 11) {
        await m.addColumn(entries, entries.title);
        await m.addColumn(entries, entries.description);
        await _titleOldEntries();
      }
      // v12 (ADR 0018): Categories and Tags have an order and a colour, and
      // Categories an icon.
      if (from < 12) {
        await m.addColumn(categories, categories.colour);
        await m.addColumn(categories, categories.icon);
        await m.addColumn(categories, categories.sortOrder);
        // A table created above (from < 5) already has them.
        if (from >= 5) {
          await m.addColumn(tags, tags.colour);
          await m.addColumn(tags, tags.sortOrder);
        }
        await _orderCategoriesAndTags();
      }
      // v13 (ADR 0011): Location-Based Currency is a synced Money setting.
      if (from < 13) {
        await m.addColumn(appSettings, appSettings.locationBasedCurrency);
      }
      // v14 (ADR 0015): a Credit Card may keep its last 4 digits.
      if (from < 14) await m.addColumn(accounts, accounts.last4);
      // v15 (ADR 0023): an edited Recurring Rule makes nothing before the
      // period it was edited in.
      // A table created above (from < 10) already has it.
      if (from >= 10 && from < 15) {
        await m.addColumn(recurringRules, recurringRules.editedOn);
      }
      // v16 (GLOSSARY, Debit Card): an Expense may say which card paid it.
      if (from < 16) await m.addColumn(entries, entries.debitCardId);
      // v17 (ADR 0036): several Cash Wallets per currency, one of them the
      // default. The one wallet each currency had becomes its default.
      if (from < 17) {
        await m.addColumn(accounts, accounts.isDefault);
        await customStatement(
          "UPDATE accounts SET is_default = 1 WHERE type = 'cashWallet' "
          'AND deleted = 0',
        );
      }
      // v18 (ADR 0037): the Monthly Budget per calendar month and the
      // Category and Tag Limits.
      if (from < 18) {
        await m.createTable(monthlyBudgets);
        await m.createTable(limits);
      }
      // v19 (ADR 0038): Installment Plans, their payments, and which plan and
      // Installment a Pending payment is for.
      if (from < 19) {
        await m.createTable(installmentPlans);
        await m.createTable(installmentPayments);
        await m.addColumn(entries, entries.installmentPlanId);
        await m.addColumn(entries, entries.installmentIndex);
      }
      // v20 (ADR 0038 amendment): an Installment Plan's quoted rate carries a
      // basis; every plan saved before it is annual. A table created above
      // (from < 19) already has the column.
      if (from >= 19 && from < 20) {
        await m.addColumn(installmentPlans, installmentPlans.rateBasis);
      }
      // v21 (ADR 0039): a plan may be a cross-currency purchase, with the
      // original purchase amount and an immutable exchange-rate snapshot. A
      // table created above (from < 19) already has the columns.
      if (from >= 19 && from < 21) {
        await m.addColumn(installmentPlans, installmentPlans.purchaseAmount);
        await m.addColumn(installmentPlans, installmentPlans.purchaseCurrency);
        await m.addColumn(installmentPlans, installmentPlans.purchaseDate);
        await m.addColumn(installmentPlans, installmentPlans.exchangeRate);
        await m.addColumn(installmentPlans, installmentPlans.exchangeRateKind);
        await m.addColumn(
          installmentPlans,
          installmentPlans.exchangeRateEffectiveDate,
        );
        await m.addColumn(
          installmentPlans,
          installmentPlans.exchangeRateRecordedDate,
        );
      }
      // v22 (ADR 0040): a plan's schedule policy — how it posts and when it
      // falls due, its request date and its grace days. A plan saved before
      // it is `simple`. The from < 19 block above already creates the table
      // with these columns, so only a v19-v21 database needs them added.
      if (from >= 19 && from < 22) {
        await m.addColumn(installmentPlans, installmentPlans.policyKind);
        await m.addColumn(installmentPlans, installmentPlans.requestDate);
        await m.addColumn(
          installmentPlans,
          installmentPlans.graceDaysPrincipal,
        );
        await m.addColumn(
          installmentPlans,
          installmentPlans.graceDaysCommission,
        );
      }
      // v23 (ADR 0041): a plan's fees and their payments. A fee's posted
      // charge is a Pending projection Entry (ADR 0022), not its own table.
      if (from < 23) {
        await m.createTable(installmentFees);
        await m.createTable(installmentFeePayments);
      }
      if (from < 24) {
        await m.createTable(mergeSeen);
        await m.createTable(mergeConflicts);
      }
      if (from < 25) {
        await m.addColumn(entries, entries.originalAmount);
        await m.addColumn(entries, entries.originalCurrency);
        await m.addColumn(entries, entries.originalRate);
        await m.addColumn(entries, entries.originalRateKind);
      }
      if (from < 26) {
        await m.addColumn(entries, entries.localTime);
        await m.addColumn(entries, entries.timeZone);
      }
      if (from < 27) {
        await m.createTable(trips);
        await m.addColumn(entries, entries.tripId);
        await m.addColumn(entries, entries.oneOff);
      } else if (from < 29) {
        // v29 (ADR 0049): a Trip may have no last day or no Trip Budget, and
        // SQLite can't make a column nullable in place.
        await m.alterTable(
          TableMigration(
            trips,
            newColumns: [if (from < 28) trips.endedOn, trips.dailyAmount],
          ),
        );
      }
      if (from < 30) {
        await m.createTable(goals);
      } else if (from < 31) {
        // v31 (#73): a Goal may have no date.
        await m.alterTable(
          TableMigration(
            goals,
            newColumns: [
              goals.every,
              goals.startedOn,
              goals.closedOn,
              // v32's and v33's too: the table is made as it is now.
              goals.reached,
              goals.usedByEntryId,
              goals.forTrip,
              goals.tripId,
              goals.askedTripId,
              goals.notes,
            ],
          ),
        );
      } else {
        if (from < 32) {
          // v32 (#74, ADR 0053): Past Goals and the Trip a Goal is for.
          await m.addColumn(goals, goals.reached);
          await m.addColumn(goals, goals.usedByEntryId);
          await m.addColumn(goals, goals.forTrip);
          await m.addColumn(goals, goals.tripId);
          await m.addColumn(goals, goals.askedTripId);
        }
        // v33 (#75, ADR 0054).
        if (from < 33) await m.addColumn(goals, goals.notes);
      }
      // v34 (#83, ADR 0055).
      if (from < 34) {
        await m.createTable(people);
        await m.createTable(billDrafts);
      }
      // v35 (#84, ADR 0056).
      if (from < 35) {
        await m.addColumn(entries, entries.personId);
        await m.addColumn(entries, entries.billId);
      }
      // v36 (#78, ADR 0058).
      if (from < 36) await m.createTable(reviewItems);
      // v37 (#153, ADR 0061).
      if (from < 37) await m.createTable(readingJobs);
      // v38 (#70, ADR 0063). A table made just above has them already.
      if (from == 36 || from == 37) {
        for (final c in [
          reviewItems.message,
          reviewItems.tries,
          reviewItems.suggestedKind,
          reviewItems.suggestedAmount,
          reviewItems.suggestedCurrency,
          reviewItems.suggestedTitle,
        ]) {
          await m.addColumn(reviewItems, c);
        }
      }
      if (from == 37) {
        for (final c in [
          readingJobs.otherTitle,
          readingJobs.otherAmount,
          readingJobs.otherCurrency,
          readingJobs.otherDay,
        ]) {
          await m.addColumn(readingJobs, c);
        }
      }
      // v39 (#161, ADR 0066). A table made above has the column already.
      if (from < 39) {
        await m.createTable(receiptLayouts);
        await m.createTable(bankWordings);
        await m.createTable(wordingEntries);
        if (from >= 36) await m.addColumn(reviewItems, reviewItems.wording);
      }
    },
    onCreate: (m) async {
      await m.createAll();
      // Seeded with the oldest possible stamp, so any edit the user makes wins
      // a Merge.
      final seed = Hlc.seed;
      await batch(
        (b) => b.insertAll(categories, [
          for (final (i, key) in builtInCategories.indexed)
            CategoriesCompanion.insert(
              id: stableId('category/$key'),
              hlc: seed,
              builtIn: Value(key),
              sortOrder: Value(i),
            ),
        ]),
      );
    },
  );
}
