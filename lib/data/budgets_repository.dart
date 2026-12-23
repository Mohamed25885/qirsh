import 'package:drift/drift.dart' hide Limit;

import '../domain/budget.dart';
import '../domain/calendar_day.dart';
import '../domain/hlc.dart';
import '../domain/money.dart';
import '../domain/rate.dart';
import 'database.dart';
import 'rates_repository.dart';
import 'tables.dart';

/// The Monthly Budget per calendar month and the Category and Tag Limits
/// (ADR 0037), and the month's spending they are compared with.
class BudgetsRepository {
  BudgetsRepository(this._db, this._hlc, this._rates);

  final AppDatabase _db;
  final HlcClock _hlc;
  final RatesRepository _rates;

  /// A month has one budget record on every phone, so a Merge sees one.
  static String monthlyBudgetId(String month) => stableId('budget/$month');

  /// One limit record per target on every phone.
  static String limitId(LimitKind kind, String targetId) =>
      stableId('limit/${kind.name}/$targetId');

  /// The Monthly Budget of [month] (as `yyyy-mm`), live.
  Stream<MonthlyBudget?> watchMonthlyBudget(String month) =>
      (_db.select(_db.monthlyBudgets)..where(
            (b) => b.id.equals(monthlyBudgetId(month)) & b.deleted.not(),
          ))
          .watchSingleOrNull();

  Future<void> setMonthlyBudget({
    required String month,
    required Money amount,
  }) async {
    if (amount.minorUnits <= 0) throw ArgumentError.value(amount, 'amount');
    final id = monthlyBudgetId(month);
    await _db.transaction(() async {
      final existing = await (_db.select(
        _db.monthlyBudgets,
      )..where((b) => b.id.equals(id))).getSingleOrNull();
      if (existing == null) {
        await _db
            .into(_db.monthlyBudgets)
            .insert(
              MonthlyBudgetsCompanion.insert(
                id: id,
                hlc: _hlc.stamp(),
                month: month,
                amount: amount.minorUnits,
                currency: amount.currency,
              ),
            );
      } else {
        await (_db.update(
          _db.monthlyBudgets,
        )..where((b) => b.id.equals(id))).write(
          MonthlyBudgetsCompanion(
            amount: Value(amount.minorUnits),
            currency: Value(amount.currency),
            deleted: const Value(false),
            hlc: Value(_hlc.stamp()),
          ),
        );
      }
    });
  }

  Future<void> removeMonthlyBudget(String month) =>
      (_db.update(_db.monthlyBudgets)..where(
            (b) => b.id.equals(monthlyBudgetId(month)) & b.deleted.not(),
          ))
          .write(
            MonthlyBudgetsCompanion(
              deleted: const Value(true),
              hlc: Value(_hlc.stamp()),
            ),
          );

  /// Every live Limit.
  Stream<List<Limit>> watchLimits() =>
      (_db.select(_db.limits)..where((l) => l.deleted.not())).watch();

  Future<void> setLimit({
    required LimitKind kind,
    required String targetId,
    required Money amount,
  }) async {
    if (amount.minorUnits <= 0) throw ArgumentError.value(amount, 'amount');
    final id = limitId(kind, targetId);
    await _db.transaction(() async {
      final existing = await (_db.select(
        _db.limits,
      )..where((l) => l.id.equals(id))).getSingleOrNull();
      if (existing == null) {
        await _db
            .into(_db.limits)
            .insert(
              LimitsCompanion.insert(
                id: id,
                hlc: _hlc.stamp(),
                kind: kind,
                targetId: targetId,
                amount: amount.minorUnits,
                currency: amount.currency,
              ),
            );
      } else {
        await (_db.update(_db.limits)..where((l) => l.id.equals(id))).write(
          LimitsCompanion(
            amount: Value(amount.minorUnits),
            currency: Value(amount.currency),
            deleted: const Value(false),
            hlc: Value(_hlc.stamp()),
          ),
        );
      }
    });
  }

  Future<void> removeLimit(LimitKind kind, String targetId) =>
      (_db.update(_db.limits)..where(
            (l) => l.id.equals(limitId(kind, targetId)) & l.deleted.not(),
          ))
          .write(
            LimitsCompanion(
              deleted: const Value(true),
              hlc: Value(_hlc.stamp()),
            ),
          );

  /// The spending of [from] (inclusive) to [before] (exclusive), in
  /// [currency]: confirmed and Pending separately, by Category and by Tag.
  /// A Refund lowers the Category it is linked to, else its own. Entries are
  /// grouped by Paid Date, so a Trip's Entries count in the month they fall
  /// in.
  Stream<BudgetSpend> watchSpending({
    required String currency,
    required CalendarDay from,
    required CalendarDay before,
  }) => _db
      .customSelect(
        'SELECT e.type, e.status, e.category_id, e.day_rate, e.day_rate_to, '
        'e.original_amount, e.original_currency, '
        'SUM(l.amount) AS net, MIN(l.currency) AS currency, '
        '(SELECT GROUP_CONCAT(et.tag_id) FROM entry_tags et '
        'WHERE et.entry_id = e.id) AS tags, '
        '(SELECT x.category_id FROM entries x '
        'WHERE x.id = e.refund_of_entry_id) AS refund_category '
        'FROM entries e JOIN legs l ON l.entry_id = e.id '
        "WHERE e.deleted = 0 AND e.type IN ('expense', 'installment', 'refund') "
        'AND e.paid_date >= ? AND e.paid_date < ? GROUP BY e.id',
        variables: [
          Variable.withString(from.toString()),
          Variable.withString(before.toString()),
        ],
        readsFrom: {_db.entries, _db.legs, _db.entryTags},
      )
      .watch()
      .asyncMap((rows) async {
        final spend = BudgetSpend(currency: currency);
        final hops = <String, RateLookup?>{};
        for (final row in rows) {
          final own = row.read<String>('currency');
          final net = row.read<int>('net');
          // An Expense's leg is negative and spending; a Refund's is positive
          // and lowers it.
          var money = Money(-net, own);
          if (row.readNullable<String>('original_currency') == currency) {
            // Paid in this very currency: no rate comes into it. The original
            // has no sign, so the Legs say which way it went.
            final original = row.read<int>('original_amount');
            money = Money(net > 0 ? -original : original, currency);
          } else if (own != currency) {
            final rate = Rate.tryParse(
              row.readNullable<String>('day_rate') ?? '',
            );
            final to = row.readNullable<String>('day_rate_to');
            if (rate == null || to == null) continue;
            money = rate.convert(money, to);
            if (to != currency) {
              final hop = hops[to] ??= await _rates.latest(to, currency);
              if (hop == null) continue;
              money = hop.rate.convert(money, currency);
            }
          }
          final value = money.minorUnits;
          final pending = row.read<String>('status') != 'confirmed';
          if (pending) {
            spend.pendingOut += value;
          } else {
            spend.confirmedOut += value;
          }
          var category = row.readNullable<String>('category_id');
          if (row.read<String>('type') == 'refund') {
            category = row.readNullable<String>('refund_category') ?? category;
          }
          if (category != null) {
            final map = pending
                ? spend.categoryPending
                : spend.categoryConfirmed;
            map[category] = (map[category] ?? 0) + value;
          }
          final tags = row.readNullable<String>('tags') ?? '';
          for (final tag in tags.split(',')) {
            if (tag.isEmpty) continue;
            final map = pending ? spend.tagPending : spend.tagConfirmed;
            map[tag] = (map[tag] ?? 0) + value;
          }
        }
        return spend;
      });
}
