import 'package:drift/drift.dart';

import 'package:uuid/uuid.dart';

import '../domain/account.dart';
import '../domain/calendar_day.dart';
import '../domain/entry.dart';
import '../domain/hlc.dart';
import '../domain/ledger.dart';
import '../domain/money.dart';
import 'database.dart';

/// A live Expense, for linking a Refund to it.
typedef ExpenseSummary = ({
  String id,
  String categoryId,
  CalendarDay paidDate,
  Money amount,
});

class EntriesRepository {
  EntriesRepository(this._db, this._hlc);

  final AppDatabase _db;
  final HlcClock _hlc;

  static const _uuid = Uuid();

  /// Records a Confirmed Expense of [amount] paid from [accountId], and
  /// returns its id. The amount must be in the Account's currency: a Cash
  /// Wallet holds exactly one.
  Future<String> logExpense({
    required String accountId,
    required Money amount,
    required String categoryId,
    required CalendarDay paidDate,
  }) => _record(
    EntryType.expense,
    expenseLegs(from: accountId, amount: amount),
    paidDate,
    categoryId: categoryId,
  );

  /// Records Income of [amount] into [accountId].
  Future<String> logIncome({
    required String accountId,
    required Money amount,
    required CalendarDay paidDate,
  }) => _record(
    EntryType.income,
    incomeLegs(into: accountId, amount: amount),
    paidDate,
  );

  /// Records a Refund into [accountId], either linked to the Expense
  /// [refundOfEntryId] or assigned to [categoryId]. A linked Refund takes the
  /// Expense's Category (ADR 0016).
  // shortcut: a Refund may exceed its Expense and may be in another
  // currency, until Reports need the two to match.
  Future<String> logRefund({
    required String accountId,
    required Money amount,
    required CalendarDay paidDate,
    String? refundOfEntryId,
    String? categoryId,
  }) async {
    if ((refundOfEntryId == null) == (categoryId == null)) {
      throw ArgumentError('A Refund needs an Expense or a Category, not both');
    }
    var category = categoryId;
    if (refundOfEntryId != null) {
      final expense =
          await (_db.select(_db.entries)..where(
                (e) =>
                    e.id.equals(refundOfEntryId) &
                    e.deleted.not() &
                    e.type.equalsValue(EntryType.expense),
              ))
              .getSingleOrNull();
      if (expense == null) {
        throw ArgumentError.value(refundOfEntryId, 'refundOfEntryId');
      }
      category = expense.categoryId;
    }
    return _record(
      EntryType.refund,
      refundLegs(into: accountId, amount: amount),
      paidDate,
      categoryId: category,
      refundOfEntryId: refundOfEntryId,
    );
  }

  /// Moves [amount] from [fromAccountId] to [toAccountId]; null is External.
  /// Into a Credit Card it is stored as a Card Payment (ADR 0016), which may
  /// be any amount at any time.
  Future<String> logTransfer({
    required String? fromAccountId,
    required String? toAccountId,
    required Money amount,
    required CalendarDay paidDate,
  }) async {
    final legs = transferLegs(
      from: fromAccountId,
      to: toAccountId,
      amount: amount,
    );
    final to = toAccountId == null ? null : await _live(toAccountId);
    return _record(
      to?.type == AccountType.creditCard
          ? EntryType.cardPayment
          : EntryType.transfer,
      legs,
      paidDate,
    );
  }

  /// A Card Payment of [amount] into the Credit Card [cardId].
  Future<String> logCardPayment({
    required String cardId,
    required String? fromAccountId,
    required Money amount,
    required CalendarDay paidDate,
  }) async {
    final card = await _live(cardId);
    if (card.type != AccountType.creditCard) {
      throw ArgumentError.value(cardId, 'cardId', 'Not a Credit Card');
    }
    return logTransfer(
      fromAccountId: fromAccountId,
      toAccountId: cardId,
      amount: amount,
      paidDate: paidDate,
    );
  }

  Future<Account> _live(String id) async {
    final account = await (_db.select(
      _db.accounts,
    )..where((a) => a.id.equals(id) & a.deleted.not())).getSingleOrNull();
    if (account == null) throw ArgumentError.value(id, 'accountId');
    return account;
  }

  /// Stores one Confirmed Entry and its [legs] together. Every Leg's Account
  /// must exist and hold the Leg's currency.
  Future<String> _record(
    EntryType type,
    List<LegDraft> legs,
    CalendarDay paidDate, {
    String? categoryId,
    String? refundOfEntryId,
  }) async {
    final id = _uuid.v4();
    await _db.transaction(() async {
      for (final leg in legs) {
        final account = await _live(leg.accountId);
        if (account.currency != leg.amount.currency) {
          throw ArgumentError.value(
            leg.amount,
            'amount',
            'Must be in the Account currency, ${account.currency}',
          );
        }
      }
      await _db
          .into(_db.entries)
          .insert(
            EntriesCompanion.insert(
              id: id,
              hlc: _hlc.stamp(),
              type: type,
              categoryId: Value(categoryId),
              refundOfEntryId: Value(refundOfEntryId),
              paidDate: paidDate.toString(),
            ),
          );
      for (final leg in legs) {
        await _db
            .into(_db.legs)
            .insert(
              LegsCompanion.insert(
                id: _uuid.v4(),
                entryId: id,
                accountId: leg.accountId,
                amount: leg.amount.minorUnits,
                currency: leg.amount.currency,
              ),
            );
      }
    });
    return id;
  }

  /// Deletes an Entry by marking it, so Merge can pass the delete on and it
  /// can be undone (ADR 0003). Its legs stop counting toward balances.
  Future<void> delete(String id) =>
      (_db.update(_db.entries)..where((e) => e.id.equals(id))).write(
        EntriesCompanion(deleted: const Value(true), hlc: Value(_hlc.stamp())),
      );

  /// The latest live Expenses in [currency], newest first, to pick one to
  /// link a Refund to.
  // shortcut: the latest 30 only, until Entries has a searchable list (#6).
  Stream<List<ExpenseSummary>> watchRecentExpenses(String currency) => _db
      .customSelect(
        'SELECT e.id, e.category_id, e.paid_date, SUM(l.amount) AS net '
        'FROM entries e JOIN legs l ON l.entry_id = e.id '
        "WHERE e.deleted = 0 AND e.type = 'expense' AND l.currency = ? "
        'GROUP BY e.id ORDER BY e.paid_date DESC, e.hlc DESC LIMIT 30',
        variables: [Variable.withString(currency)],
        readsFrom: {_db.entries, _db.legs},
      )
      .map((row) {
        final d = row.read<String>('paid_date').split('-').map(int.parse);
        return (
          id: row.read<String>('id'),
          categoryId: row.read<String>('category_id'),
          paidDate: CalendarDay(d.elementAt(0), d.elementAt(1), d.elementAt(2)),
          amount: Money(-row.read<int>('net'), currency),
        );
      })
      .watch();

  /// Money in, money out and External inflows for Paid Dates from [from] up
  /// to, not including, [before], in [currency] (ADR 0016).
  Stream<CashFlow> watchCashFlow(
    String currency,
    CalendarDay from,
    CalendarDay before,
  ) => _db
      .customSelect(
        'SELECT e.type, SUM(l.amount) AS net '
        'FROM entries e JOIN legs l ON l.entry_id = e.id '
        'WHERE e.deleted = 0 AND l.currency = ? AND e.paid_date >= ? '
        'AND e.paid_date < ? GROUP BY e.id',
        variables: [
          Variable.withString(currency),
          Variable.withString(from.toString()),
          Variable.withString(before.toString()),
        ],
        readsFrom: {_db.entries, _db.legs},
      )
      .map(
        (row) => (
          type: EntryType.values.byName(row.read<String>('type')),
          net: Money(row.read<int>('net'), currency),
        ),
      )
      .watch()
      .map((entries) => CashFlow.of(entries, currency));
}
