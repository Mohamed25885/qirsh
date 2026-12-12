import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../domain/account.dart';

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

/// The single settings record, with id `stableId('settings')`.
class AppSettings extends Table with SyncRecord {
  TextColumn get defaultCurrency => text()();

  /// `ar` or `en`.
  TextColumn get language => text()();
}

class Accounts extends Table with SyncRecord {
  TextColumn get type => textEnum<AccountType>()();
  TextColumn get currency => text()();
}

/// Built-in Categories, seeded on first launch in this order.
const builtInCategories = [
  'food',
  'transport',
  'lodging',
  'shopping',
  'bills',
  'other',
];

class Categories extends Table with SyncRecord {
  /// The key of a built-in Category, from [builtInCategories]; its name comes
  /// from the translations.
  TextColumn get builtIn => text().nullable()();
}
