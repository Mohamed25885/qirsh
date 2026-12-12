import 'package:drift/drift.dart';

import 'package:uuid/uuid.dart';

import '../domain/entry.dart';
import '../domain/hlc.dart';
import '../domain/money.dart';
import 'database.dart';

class EntriesRepository {
  EntriesRepository(this._db, this._hlc);

  final AppDatabase _db;
  final HlcClock _hlc;

  /// Records a Confirmed Expense of [amount] paid from [accountId], and
  /// returns its id.
  Future<String> logExpense({
    required String accountId,
    required Money amount,
    required String categoryId,
    required DateTime paidDate,
  }) async {
    if (amount.minorUnits <= 0) throw ArgumentError.value(amount, 'amount');
    const uuid = Uuid();
    final id = uuid.v4();
    await _db.transaction(() async {
      await _db
          .into(_db.entries)
          .insert(
            EntriesCompanion.insert(
              id: id,
              hlc: _hlc.tick().toString(),
              type: EntryType.expense,
              categoryId: Value(categoryId),
              paidDate: _day(paidDate),
            ),
          );
      await _db
          .into(_db.legs)
          .insert(
            LegsCompanion.insert(
              id: uuid.v4(),
              entryId: id,
              accountId: accountId,
              amount: -amount.minorUnits,
              currency: amount.currency,
            ),
          );
    });
    return id;
  }

  /// Deletes an Entry by marking it, so Merge can pass the delete on and it
  /// can be undone (ADR 0003). Its legs stop counting toward balances.
  Future<void> delete(String id) =>
      (_db.update(_db.entries)..where((e) => e.id.equals(id))).write(
        EntriesCompanion(
          deleted: const Value(true),
          hlc: Value(_hlc.tick().toString()),
        ),
      );
}

String _day(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}'
    '-${d.day.toString().padLeft(2, '0')}';
