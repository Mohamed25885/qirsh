import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../domain/account.dart';
import '../domain/calendar_day.dart';
import '../domain/goal.dart';
import '../domain/hlc.dart';
import '../domain/money.dart';
import 'accounts_repository.dart';
import 'database.dart';
import 'tables.dart';

export '../domain/goal.dart';

/// A Goal and what its Goal Account holds, in that Account's currency: in
/// all, when the month started, and what the month brought.
typedef GoalFacts = ({Goal goal, Money balance, Money start, Money arrived});

/// Goals and their Goal Accounts, kept in step (ADR 0026, 0051). A Goal is
/// there for as long as its Goal Account is.
class GoalsRepository {
  GoalsRepository(this._db, this._hlc);

  final AppDatabase _db;
  final HlcClock _hlc;
  static const _uuid = Uuid();

  /// Every live Goal with its balance, the soonest date first, updating live.
  /// The month is the one [today] is in.
  Stream<List<GoalFacts>> watchAll(CalendarDay today) => _db
      .customSelect(
        'SELECT g.*, a.name AS name, a.currency AS kept_in, '
        'a.opening_balance + COALESCE(SUM(m.amount), 0) AS balance, '
        'a.opening_balance + COALESCE(SUM('
        'CASE WHEN m.paid_date < ?1 THEN m.amount END), 0) AS start, '
        'COALESCE(SUM(CASE WHEN m.paid_date >= ?1 AND m.paid_date < ?2 '
        'THEN m.amount END), 0) AS arrived '
        'FROM goals g JOIN accounts a ON a.id = g.account_id '
        'LEFT JOIN (SELECT l.account_id, l.amount, e.paid_date FROM legs l '
        'JOIN entries e ON e.id = l.entry_id '
        'WHERE e.deleted = 0 AND e.status = $confirmedStatusSql) m '
        'ON m.account_id = a.id '
        'WHERE a.deleted = 0 GROUP BY g.id ORDER BY g.target_date, g.id',
        variables: [
          Variable.withString('${today.firstOfMonth}'),
          Variable.withString('${today.firstOfNextMonth}'),
        ],
        readsFrom: {_db.goals, _db.accounts, _db.legs, _db.entries},
      )
      .map((r) {
        final row = _db.goals.map(r.data);
        final keptIn = r.read<String>('kept_in');
        Money money(String column) => Money(r.read<int>(column), keptIn);
        return (
          goal: Goal(
            id: row.id,
            name: r.read<String?>('name') ?? '',
            accountId: row.accountId,
            target: Money(row.target, row.currency),
            date: CalendarDay.parse(row.targetDate),
            affordable: row.affordable == null
                ? null
                : Money(row.affordable!, row.currency),
            parentId: row.parentId,
          ),
          balance: money('balance'),
          start: money('start'),
          arrived: money('arrived'),
        );
      })
      .watch();

  /// Saves a new Goal and its Goal Account, which keeps its money in
  /// [keptIn]. Under an Account ([parentId]: a Bank Account or Cash Wallet)
  /// that is the Account's own currency. Returns the Goal's id.
  Future<String> create({
    required String name,
    required Money target,
    required CalendarDay date,
    Money? affordable,
    required String keptIn,
    String? parentId,
  }) => _db.transaction(() async {
    _check(name, target, affordable);
    if (!Money.currencies.contains(keptIn)) {
      throw ArgumentError.value(keptIn, 'keptIn');
    }
    if (parentId != null) {
      final parent =
          await (_db.select(_db.accounts)
                ..where((a) => a.id.equals(parentId) & a.deleted.not()))
              .getSingleOrNull();
      if (parent == null ||
          parent.currency != keptIn ||
          !const [
            AccountType.bankAccount,
            AccountType.cashWallet,
          ].contains(parent.type)) {
        throw ArgumentError.value(parentId, 'parentId');
      }
    }
    final accountId = _uuid.v4(), id = _uuid.v4();
    await _db
        .into(_db.accounts)
        .insert(
          AccountsCompanion.insert(
            id: accountId,
            hlc: _hlc.stamp(),
            type: AccountType.goalAccount,
            currency: keptIn,
            name: Value(name.trim()),
          ),
        );
    await _db
        .into(_db.goals)
        .insert(
          GoalsCompanion.insert(
            id: id,
            hlc: _hlc.stamp(),
            accountId: accountId,
            parentId: Value(parentId),
            target: target.minorUnits,
            affordable: Value(affordable?.minorUnits),
            currency: target.currency,
            targetDate: '$date',
          ),
        );
    return id;
  });

  /// Changes Goal [id] to exactly this. Where its money is kept stays.
  Future<void> update(
    String id, {
    required String name,
    required Money target,
    required CalendarDay date,
    Money? affordable,
  }) => _db.transaction(() async {
    _check(name, target, affordable);
    final accountId = await _accountOf(id);
    // The Goal Account is stamped with every edit, not only a new name: the
    // edit then counts against a delete on another phone, which is there.
    await (_db.update(
      _db.accounts,
    )..where((a) => a.id.equals(accountId))).write(
      AccountsCompanion(name: Value(name.trim()), hlc: Value(_hlc.stamp())),
    );
    await (_db.update(_db.goals)..where((g) => g.id.equals(id))).write(
      GoalsCompanion(
        target: Value(target.minorUnits),
        affordable: Value(affordable?.minorUnits),
        currency: Value(target.currency),
        targetDate: Value('$date'),
        hlc: Value(_hlc.stamp()),
      ),
    );
  });

  /// Deletes Goal [id] by deleting its Goal Account, once that is empty:
  /// otherwise [AccountNotSettledException] (ADR 0015).
  Future<void> delete(String id) => _db.transaction(
    () async => AccountsRepository(_db, _hlc).delete(await _accountOf(id)),
  );

  Future<String> _accountOf(String id) async {
    final goal = await (_db.select(
      _db.goals,
    )..where((g) => g.id.equals(id))).getSingleOrNull();
    if (goal == null) throw ArgumentError.value(id, 'id');
    return goal.accountId;
  }

  static void _check(String name, Money target, Money? affordable) {
    if (name.trim().isEmpty) throw ArgumentError.value(name, 'name');
    if (target.minorUnits <= 0) throw ArgumentError.value(target, 'target');
    if (affordable != null &&
        (affordable.minorUnits <= 0 ||
            affordable.currency != target.currency)) {
      throw ArgumentError.value(affordable, 'affordable');
    }
  }
}
