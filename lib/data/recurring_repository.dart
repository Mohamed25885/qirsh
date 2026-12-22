import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:uuid/uuid.dart';

import '../domain/calendar_day.dart';
import '../domain/entry.dart';
import '../domain/hlc.dart';
import '../domain/money.dart';
import '../domain/recurrence.dart';
import '../domain/recurring_edit.dart';
import '../domain/recurring_rule.dart';
import 'database.dart';
import 'entries_repository.dart';
import 'tables.dart';

/// Recurring Rules, and the Pending Entries they make (ADR 0023).
class RecurringRepository {
  RecurringRepository(this._db, this._hlc, this._entries);

  final AppDatabase _db;
  final HlcClock _hlc;
  final EntriesRepository _entries;

  /// How far back an occurrence is still made when the app wasn't opened.
  // shortcut: a rule that starts years ago, or an app closed for over a year,
  // skips what is older than this, until a screen lets the user choose.
  static const catchUp = 366;

  /// The id of the Entry for [ruleId] on [day]. Every phone works it out the
  /// same way, so Merge sees one Entry however many phones made it
  /// (ADR 0009). The format is fixed once shipped.
  static String occurrenceId(String ruleId, CalendarDay day) =>
      stableId('recurring/$ruleId/$day');

  /// Reads occurrence ids back: every id [occurrenceId] gives [ruleId] on a
  /// day from [from] to [to], with its day. The ids are UUID v5 hashes, so
  /// they are read back by working out each candidate.
  static Map<String, CalendarDay> occurrenceIds(
    String ruleId,
    CalendarDay from,
    CalendarDay to,
  ) => {
    for (var day = from; day <= to; day = day.plusDays(1))
      occurrenceId(ruleId, day): day,
  };

  /// The days from [from] to [to] whose occurrence of [ruleId] was purged
  /// down to a bare Delete Marker. Its period stays taken (ADR 0023).
  Future<List<CalendarDay>> _purgedDays(
    String ruleId,
    CalendarDay from,
    CalendarDay to,
  ) async {
    final ids = occurrenceIds(ruleId, from, to);
    final keys = ids.keys.toList();
    final days = <CalendarDay>[];
    // In chunks, under SQLite's limit on variables.
    for (var i = 0; i < keys.length; i += 500) {
      final chunk = keys.sublist(
        i,
        i + 500 > keys.length ? keys.length : i + 500,
      );
      final found = await (_db.select(
        _db.deleteMarkers,
      )..where((m) => m.id.isIn(chunk))).get();
      days.addAll([for (final m in found) ids[m.id]!]);
    }
    return days;
  }

  /// The first day [_purgedDays] looks at for a period starting on [first].
  // shortcut: a period longer than two years (every N years) is only searched
  // back two years for purged occurrences; search all of it if that matters.
  CalendarDay _purgeSearchFrom(CalendarDay first, CalendarDay today) {
    final limit = today.plusDays(-2 * catchUp);
    return first > limit ? first : limit;
  }

  /// Saves [draft] (`RecurringRule.draft`) and returns its id. An Expense
  /// needs a Category, Income has none, and the amount must be above zero, in
  /// the Account's currency.
  Future<String> add(RecurringRule draft) async {
    await _check(draft);
    final id = const Uuid().v4();
    await _db
        .into(_db.recurringRules)
        .insert(
          _fields(draft).copyWith(id: Value(id), hlc: Value(_hlc.stamp())),
        );
    return id;
  }

  /// Gives the rule [id] the values of [draft], checked as [add] checks a new
  /// one, on [today], then makes what is due. Returns how many Pending
  /// occurrences the edit discarded, so the screen can say so.
  ///
  /// Confirmed occurrences never change. Each live Pending one takes the new
  /// values and a new stamp, so the edit wins on Merge, and keeps its id; it
  /// moves as [planRuleEdit] says. Nothing is made for a period before
  /// today's, and no Delete Marker is written (ADR 0023).
  Future<int> update(String id, RecurringRule draft, CalendarDay today) async {
    await _check(draft);
    final rule = RecurringRule(
      id: id,
      kind: draft.kind,
      name: draft.name,
      accountId: draft.accountId,
      amount: draft.amount,
      recurrence: draft.recurrence,
      start: draft.start,
      categoryId: draft.categoryId,
      estimated: draft.estimated,
      remindDaysBefore: draft.remindDaysBefore,
    );
    final discarded = await _db.transaction(() async {
      final changed =
          await (_db.update(
            _db.recurringRules,
          )..where((r) => r.id.equals(id) & r.deleted.not())).write(
            _fields(rule).copyWith(
              hlc: Value(_hlc.stamp()),
              editedOn: Value(today.toString()),
            ),
          );
      if (changed == 0) throw ArgumentError.value(id, 'id');
      final made = await (_db.select(
        _db.entries,
      )..where((e) => e.recurringRuleId.equals(id))).get();
      final waiting = [
        for (final e in made)
          if (!e.deleted && e.status == EntryStatus.pending)
            rule.recurrence.periodOf(rule.start, CalendarDay.parse(e.paidDate)),
      ]..sort();
      final purged = waiting.isEmpty
          ? const <CalendarDay>[]
          : await _purgedDays(
              id,
              _purgeSearchFrom(
                rule.recurrence.periodStart(rule.start, waiting.first),
                today,
              ),
              rule.recurrence
                  .periodStart(rule.start, waiting.last + 1)
                  .plusDays(-1),
            );
      final plan = planRuleEdit(rule, today, [
        for (final e in made)
          (
            id: e.id,
            day: CalendarDay.parse(e.paidDate),
            pending: e.status == EntryStatus.pending,
            deleted: e.deleted,
          ),
        for (final day in purged)
          (id: occurrenceId(id, day), day: day, pending: true, deleted: true),
      ]);
      for (final (:id, :to) in plan) {
        if (to == null) {
          await _entries.discard(id);
        } else {
          await _entries.rewritePendingOccurrence(
            id,
            type: rule.kind,
            title: rule.name,
            accountId: rule.accountId,
            amount: rule.amount,
            categoryId: rule.categoryId,
            estimated: rule.estimated,
            paidDate: to,
          );
        }
      }
      return plan.where((c) => c.to == null).length;
    });
    await generateDue(today);
    return discarded;
  }

  Future<void> _check(RecurringRule rule) async {
    final RecurringRule(
      :kind,
      :name,
      :accountId,
      :amount,
      :recurrence,
      :categoryId,
      :remindDaysBefore,
    ) = rule;
    if (kind != EntryType.expense && kind != EntryType.income) {
      throw ArgumentError.value(kind, 'kind');
    }
    if (name.trim().isEmpty) throw ArgumentError.value(name, 'name');
    if (amount.minorUnits <= 0) throw ArgumentError.value(amount, 'amount');
    if (recurrence.every < 1) throw ArgumentError.value(recurrence, 'every');
    if ((kind == EntryType.expense) != (categoryId != null)) {
      throw ArgumentError.value(categoryId, 'categoryId');
    }
    if (remindDaysBefore != null && remindDaysBefore < 0) {
      throw ArgumentError.value(remindDaysBefore, 'remindDaysBefore');
    }
    final account =
        await (_db.select(_db.accounts)
              ..where((a) => a.id.equals(accountId) & a.deleted.not()))
            .getSingleOrNull();
    if (account == null ||
        account.type.onlyMoves ||
        account.currency != amount.currency) {
      throw ArgumentError.value(accountId, 'accountId');
    }
  }

  /// The rule's own values, without its id and stamp.
  static RecurringRulesCompanion _fields(RecurringRule r) =>
      RecurringRulesCompanion(
        kind: Value(r.kind),
        name: Value(r.name.trim()),
        accountId: Value(r.accountId),
        amount: Value(r.amount.minorUnits),
        currency: Value(r.amount.currency),
        categoryId: Value(r.categoryId),
        unit: Value(r.recurrence.unit),
        every: Value(r.recurrence.every),
        startDate: Value(r.start.toString()),
        estimated: Value(r.estimated),
        remindDaysBefore: Value(r.remindDaysBefore),
      );

  /// Gives every Pending occurrence no one has touched its rule's values. Two
  /// phones can have made it from an old and a new version of the rule, and a
  /// Merge can't tell which was right (ADR 0044).
  Future<void> syncPending() => _db.transaction(() async {
    final rules = {
      for (final r in await (_db.select(
        _db.recurringRules,
      )..where((r) => r.deleted.not())).get())
        r.id: _rule(r),
    };
    final made =
        await (_db.select(_db.entries)..where(
              (e) =>
                  e.recurringRuleId.isNotNull() &
                  e.hlc.equals(Hlc.seed) &
                  e.deleted.not() &
                  e.status.equalsValue(EntryStatus.pending),
            ))
            .get();
    for (final e in made) {
      final rule = rules[e.recurringRuleId];
      if (rule == null) continue;
      await _entries.rewritePendingOccurrence(
        e.id,
        type: rule.kind,
        title: rule.name,
        accountId: rule.accountId,
        amount: rule.amount,
        categoryId: rule.categoryId,
        estimated: rule.estimated,
        paidDate: CalendarDay.parse(e.paidDate),
        untouched: true,
      );
    }
  });

  /// Stops a rule. What it already made stays, in the Inbox or confirmed.
  Future<void> delete(String id) =>
      (_db.update(_db.recurringRules)..where((r) => r.id.equals(id))).write(
        RecurringRulesCompanion(
          deleted: const Value(true),
          hlc: Value(_hlc.stamp()),
        ),
      );

  /// Every live rule, oldest first, updating live.
  Stream<List<RecurringRule>> watch() =>
      (_db.select(_db.recurringRules)
            ..where((r) => r.deleted.not())
            ..orderBy([(r) => OrderingTerm.asc(r.startDate)]))
          .watch()
          .map((rows) => [for (final r in rows) _rule(r)]);

  static RecurringRule _rule(RuleRow r) => RecurringRule(
    id: r.id,
    kind: r.kind,
    name: r.name,
    accountId: r.accountId,
    amount: Money(r.amount, r.currency),
    categoryId: r.categoryId,
    recurrence: Recurrence(r.unit, r.every),
    start: CalendarDay.parse(r.startDate),
    estimated: r.estimated,
    remindDaysBefore: r.remindDaysBefore,
  );

  /// Makes a Pending Entry for every occurrence of every rule that has come
  /// round by [today] and has none yet, and returns how many it made. Safe to
  /// run at any time and as often as you like: an occurrence's id is fixed, so
  /// each is made once, however long the app was closed. One that was
  /// confirmed, discarded or purged is never made again. A rule that can't
  /// run (its Account was deleted) is skipped and the others still do.
  Future<int> generateDue(CalendarDay today) async {
    var made = 0;
    final rules = await (_db.select(
      _db.recurringRules,
    )..where((r) => r.deleted.not())).get();
    for (final r in rules) {
      final rule = _rule(r);
      int period(CalendarDay day) => rule.recurrence.periodOf(rule.start, day);
      final oldest = today.plusDays(-catchUp);
      final from = rule.start > today
          ? today
          : (rule.start > oldest ? rule.start : oldest);
      // One occurrence a period, whatever became of it (ADR 0023).
      final taken = {
        for (final e in await (_db.select(
          _db.entries,
        )..where((e) => e.recurringRuleId.equals(rule.id))).get())
          period(CalendarDay.parse(e.paidDate)),
      };
      for (final day in await _purgedDays(
        rule.id,
        _purgeSearchFrom(
          rule.recurrence.periodStart(rule.start, period(from)),
          today,
        ),
        today,
      )) {
        taken.add(period(day));
      }
      final edited = r.editedOn == null
          ? null
          : period(CalendarDay.parse(r.editedOn!));
      for (final day in rule.recurrence.between(rule.start, from, today)) {
        if (edited != null && period(day) < edited) continue;
        if (!taken.add(period(day))) continue;
        try {
          if (await _entries.logPendingOccurrence(
            title: rule.name,
            id: occurrenceId(rule.id, day),
            ruleId: rule.id,
            type: rule.kind,
            accountId: rule.accountId,
            amount: rule.amount,
            categoryId: rule.categoryId,
            paidDate: day,
            estimated: rule.estimated,
          )) {
            made++;
          }
        } on Object catch (error) {
          debugPrint('Rule ${rule.id} on $day failed: $error');
          break;
        }
      }
    }
    return made;
  }
}
