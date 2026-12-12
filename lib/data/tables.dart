import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../domain/account.dart';
import '../domain/entry.dart';

/// Columns every synced record carries (ADR 0003): a UUID, the HLC stamp of
/// its last change, and a delete marker instead of removing the row.
mixin SyncRecord on Table {
  TextColumn get id => text()();
  TextColumn get hlc => text()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// The same UUID on every device for a record each device creates on its own,
/// so Merge sees one record, not two (ADR 0009).
String stableId(String name) =>
    const Uuid().v5('2d7e8c34-c7f5-4e4c-af60-909a81bf70cd', name);

/// The single settings record, with id `stableId('settings')`. Only money
/// settings live here, because they sync; device preferences such as the
/// language stay on the phone (ADR 0011).
class AppSettings extends Table with SyncRecord {
  TextColumn get defaultCurrency => text()();
}

class Accounts extends Table with SyncRecord {
  TextColumn get type => textEnum<AccountType>()();
  TextColumn get currency => text()();

  /// What the user called it. Null for a Cash Wallet, whose name comes from
  /// the translations.
  TextColumn get name => text().nullable()();

  /// What the Account held when the user started tracking it, in the
  /// currency's smallest unit. It counts toward the balance, but is not an
  /// Entry (ADR 0015).
  IntColumn get openingBalance => integer().withDefault(const Constant(0))();

  /// Credit Card only: the limit, in the currency's smallest unit.
  IntColumn get creditLimit => integer().nullable()();

  /// Credit Card only: Statement Day and Due Day, 1 to 31.
  IntColumn get statementDay => integer().nullable()();
  IntColumn get dueDay => integer().nullable()();
}

/// A Debit Card: a name and the last 4 digits of its number, attached to one
/// Bank Account. Not an Account, so it has no balance and no Legs.
class DebitCards extends Table with SyncRecord {
  TextColumn get bankAccountId => text().references(Accounts, #id)();
  TextColumn get name => text()();
  TextColumn get last4 => text()();
}

/// Built-in Categories, seeded on first launch in this order. Each key is
/// part of its Category's fixed id (`stableId('category/<key>')`), so keys
/// never change. `lodging` is the Category whose Coverage will default to
/// Nights.
const builtInCategories = [
  'food',
  'groceries',
  'transport',
  'lodging',
  'shopping',
  'bills_utilities',
  'health',
  'entertainment',
  'travel_activities',
  'fees',
  'gifts',
  'other',
];

class Categories extends Table with SyncRecord {
  /// The key of a built-in Category, from [builtInCategories]; its name comes
  /// from the translations.
  TextColumn get builtIn => text().nullable()();
}

class Entries extends Table with SyncRecord {
  TextColumn get type => textEnum<EntryType>()();
  TextColumn get categoryId => text().nullable().references(Categories, #id)();

  /// A Refund's linked Expense, if it has one (ADR 0016).
  TextColumn get refundOfEntryId =>
      text().nullable().references(Entries, #id)();

  /// A [CalendarDay] as `yyyy-mm-dd`: the day money left or entered the
  /// Account.
  TextColumn get paidDate => text()();
}

/// One Account, a signed amount and its currency (ADR 0005). Legs are part of
/// their Entry's record: they share its HLC stamp and delete marker
/// (ADR 0009).
class Legs extends Table {
  TextColumn get id => text()();
  TextColumn get entryId => text().references(Entries, #id)();
  TextColumn get accountId => text().references(Accounts, #id)();

  /// In the currency's smallest unit.
  IntColumn get amount => integer()();
  TextColumn get currency => text()();

  @override
  Set<Column> get primaryKey => {id};
}
