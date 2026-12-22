import 'dart:convert';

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
/// all, when the month started, and what the month brought. A Weekly or
/// Monthly Goal has its [moves] too.
typedef GoalFacts = ({
  Goal goal,
  Money balance,
  Money start,
  Money arrived,
  List<GoalMove> moves,
});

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
        'THEN m.amount END), 0) AS arrived, '
        "CASE WHEN g.every IS NULL THEN '[]' ELSE json_group_array("
        'json_array(m.paid_date, m.amount)) '
        'FILTER (WHERE m.paid_date IS NOT NULL) END AS moves '
        'FROM goals g JOIN accounts a ON a.id = g.account_id '
        'LEFT JOIN (SELECT l.account_id, l.amount, e.paid_date FROM legs l '
        'JOIN entries e ON e.id = l.entry_id '
        'WHERE e.deleted = 0 AND e.status = $confirmedStatusSql) m '
        'ON m.account_id = a.id '
        'WHERE a.deleted = 0 GROUP BY g.id '
        'ORDER BY g.target_date IS NULL, g.target_date, g.id',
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
            date: _day(row.targetDate),
            every: row.every,
            started: _day(row.startedOn),
            affordable: row.affordable == null
                ? null
                : Money(row.affordable!, row.currency),
            parentId: row.parentId,
            trip: row.forTrip ? (tripId: row.tripId) : null,
            askedTripId: row.askedTripId,
            notes: row.notes,
          ),
          balance: money('balance'),
          start: money('start'),
          arrived: money('arrived'),
          moves: [
            for (final [day as String, amount as int]
                in jsonDecode(r.read<String>('moves')) as List)
              (day: CalendarDay.parse(day), amount: Money(amount, keptIn)),
          ],
        );
      })
      .watch();

  /// The Goals that were used or stopped, the latest first, updating live.
  Stream<List<PastGoal>> watchPast() => _db
      .customSelect(
        'SELECT g.id, g.closed_on, g.reached, g.every, a.name, a.currency, '
        'l.amount, (SELECT o.account_id FROM legs o WHERE o.entry_id = e.id '
        'AND o.account_id <> a.id) AS to_id '
        'FROM goals g JOIN accounts a ON a.id = g.account_id '
        'LEFT JOIN entries e ON e.id = g.used_by_entry_id AND e.deleted = 0 '
        'LEFT JOIN legs l ON l.entry_id = e.id AND l.account_id = a.id '
        // One that a Merge brought back is live again.
        'WHERE a.deleted = 1 AND g.closed_on IS NOT NULL '
        'ORDER BY g.closed_on DESC, g.hlc DESC',
        readsFrom: {_db.goals, _db.accounts, _db.legs, _db.entries},
      )
      .map((r) {
        final amount = r.read<int?>('amount');
        return PastGoal(
          id: r.read('id'),
          name: r.read<String?>('name') ?? '',
          closed: CalendarDay.parse(r.read('closed_on')),
          reached: r.read('reached'),
          every: switch (r.read<String?>('every')) {
            final name? => GoalEvery.values.byName(name),
            null => null,
          },
          amount: amount == null ? null : Money(-amount, r.read('currency')),
          toAccountId: r.read('to_id'),
        );
      })
      .watch();

  /// The name of every Goal Account by its id, also of the Goals that are gone.
  Stream<Map<String, String>> watchAccountNames() =>
      (_db.select(_db.accounts)
            ..where((a) => a.type.equalsValue(AccountType.goalAccount)))
          .watch()
          .map((all) => {for (final a in all) a.id: a.name ?? ''});

  static CalendarDay? _day(String? text) =>
      text == null ? null : CalendarDay.parse(text);

  /// Saves a new Goal, by a [date] or [every] week or month from [started] on,
  /// and its Goal Account, which keeps its money in [keptIn]. Under an Account
  /// ([parentId]: a Bank Account or Cash Wallet) that is the Account's own
  /// currency. Returns the Goal's id.
  Future<String> create({
    required String name,
    required Money target,
    CalendarDay? date,
    GoalEvery? every,
    CalendarDay? started,
    Money? affordable,
    required String keptIn,
    String? parentId,
    TripLink? trip,
    bool notes = true,
  }) => _db.transaction(() async {
    _check(name, target, affordable, byDate: date != null);
    if ((date == null) == (every == null)) throw ArgumentError.value(date);
    if ((started == null) != (every == null)) {
      throw ArgumentError.value(started, 'started');
    }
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
            targetDate: Value(date?.toString()),
            every: Value(every),
            startedOn: Value(started?.toString()),
            forTrip: Value(trip != null),
            tripId: Value(trip?.tripId),
            notes: Value(notes),
          ),
        );
    return id;
  });

  /// Changes Goal [id] to exactly this. Where its money is kept stays, and so
  /// does its kind: only a Goal by a date has a [date].
  Future<void> update(
    String id, {
    required String name,
    required Money target,
    CalendarDay? date,
    Money? affordable,
  }) => _db.transaction(() async {
    _check(name, target, affordable, byDate: date != null);
    final goal = await _goal(id);
    if ((date == null) == (goal.every == null)) throw ArgumentError.value(date);
    final accountId = goal.accountId;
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
        targetDate: Value(date?.toString()),
        hlc: Value(_hlc.stamp()),
      ),
    );
  });

  /// Says which Trip Goal [id] is for; null for none.
  Future<void> link(String id, TripLink? trip) => _write(
    id,
    GoalsCompanion(forTrip: Value(trip != null), tripId: Value(trip?.tripId)),
  );

  /// Turns the notifications of Goal [id] on or off.
  Future<void> setNotes(String id, bool on) =>
      _write(id, GoalsCompanion(notes: Value(on)));

  /// The start of Trip [tripId] has asked to use Goal [id]: it asks once.
  Future<void> tripAsked(String id, String tripId) =>
      _write(id, GoalsCompanion(askedTripId: Value(tripId)));

  Future<void> _write(String id, GoalsCompanion change) =>
      (_db.update(_db.goals)..where((g) => g.id.equals(id))).write(
        change.copyWith(hlc: Value(_hlc.stamp())),
      );

  /// Deletes Goal [id] by deleting its Goal Account, once that is empty:
  /// otherwise [AccountNotSettledException] (ADR 0015).
  Future<void> delete(String id) => _db.transaction(() async {
    final goal = await _goal(id);
    await AccountsRepository(_db, _hlc).delete(goal.accountId);
    // Closed once and brought back by a Merge: deleted now, not a Past Goal.
    if (goal.closedOn != null) {
      await _write(id, const GoalsCompanion(closedOn: Value(null)));
    }
  });

  /// Ends the Goal of the empty Goal Account [accountId] on day [on]: its
  /// Goal Account is deleted, and it is one of the Past Goals. [entryId] took
  /// its money, and [reached] says whether its target was met.
  Future<void> close(
    String accountId,
    CalendarDay on, {
    String? entryId,
    bool reached = false,
  }) => _db.transaction(() async {
    await (_db.update(
      _db.goals,
    )..where((g) => g.accountId.equals(accountId))).write(
      GoalsCompanion(
        closedOn: Value('$on'),
        reached: Value(reached),
        usedByEntryId: Value(entryId),
        hlc: Value(_hlc.stamp()),
      ),
    );
    await AccountsRepository(_db, _hlc).delete(accountId);
  });

  Future<GoalRow> _goal(String id) async {
    final goal = await (_db.select(
      _db.goals,
    )..where((g) => g.id.equals(id))).getSingleOrNull();
    if (goal == null) throw ArgumentError.value(id, 'id');
    return goal;
  }

  static void _check(
    String name,
    Money target,
    Money? affordable, {
    required bool byDate,
  }) {
    if (name.trim().isEmpty) throw ArgumentError.value(name, 'name');
    if (target.minorUnits <= 0) throw ArgumentError.value(target, 'target');
    if (affordable != null &&
        (!byDate ||
            affordable.minorUnits <= 0 ||
            affordable.currency != target.currency)) {
      throw ArgumentError.value(affordable, 'affordable');
    }
  }
}
