import 'package:drift/drift.dart';

import 'package:uuid/uuid.dart';

import '../domain/calendar_day.dart';
import '../domain/entry.dart';
import '../domain/hlc.dart';
import '../domain/money.dart';
import 'database.dart';

class EntriesRepository {
  EntriesRepository(this._db, this._hlc);

  final AppDatabase _db;
  final HlcClock _hlc;

  /// Records a Confirmed Expense of [amount] paid from [accountId], and
  /// returns its id. The amount must be in the Account's currency: a Cash
  /// Wallet holds exactly one.
  Future<String> logExpense({
    required String accountId,
    required Money amount,
    required String categoryId,
    required CalendarDay paidDate,
  }) async {
    if (amount.minorUnits <= 0) throw ArgumentError.value(amount, 'amount');
    const uuid = Uuid();
    final id = uuid.v4();
    await _db.transaction(() async {
      final account =
          await (_db.select(_db.accounts)
                ..where((a) => a.id.equals(accountId) & a.deleted.not()))
              .getSingleOrNull();
      if (account == null) throw ArgumentError.value(accountId, 'accountId');
      if (account.currency != amount.currency) {
        throw ArgumentError.value(
          amount,
          'amount',
          'Must be in the Account currency, ${account.currency}',
        );
      }
      await _db
          .into(_db.entries)
          .insert(
            EntriesCompanion.insert(
              id: id,
              hlc: _hlc.stamp(),
              type: EntryType.expense,
              categoryId: Value(categoryId),
              paidDate: paidDate.toString(),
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
        EntriesCompanion(deleted: const Value(true), hlc: Value(_hlc.stamp())),
      );
}
