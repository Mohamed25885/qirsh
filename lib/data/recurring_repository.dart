import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:uuid/uuid.dart';

import '../domain/calendar_day.dart';
import '../domain/entry.dart';
import '../domain/hlc.dart';
import '../domain/money.dart';
import '../domain/recurrence.dart';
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

  /// Saves a rule and returns its id. An Expense needs a [categoryId], Income
  /// has none, and the amount must be above zero, in the Account's currency.
  Future<String> add({
    required EntryType kind,
    required String name,
    required String accountId,
    required Money amount,
    required Recurrence recurrence,
    required CalendarDay start,
    String? categoryId,
    bool estimated = false,
    int? remindDaysBefore = 1,
  }) async {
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
    if (account == null || account.currency != amount.currency) {
      throw ArgumentError.value(accountId, 'accountId');
    }
    final id = const Uuid().v4();
    await _db
        .into(_db.recurringRules)
        .insert(
          RecurringRulesCompanion.insert(
            id: id,
            hlc: _hlc.stamp(),
            kind: kind,
            name: name.trim(),
            accountId: accountId,
            amount: amount.minorUnits,
            currency: amount.currency,
            categoryId: Value(categoryId),
            unit: recurrence.unit,
            every: Value(recurrence.every),
            startDate: start.toString(),
            estimated: Value(estimated),
            remindDaysBefore: Value(remindDaysBefore),
          ),
        );
    return id;
  }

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
      final from = rule.start.daysUntil(today) < 0
          ? today
          : _later(rule.start, today.plusDays(-catchUp));
      for (final day in rule.recurrence.between(rule.start, from, today)) {
        try {
          if (await _entries.logPendingOccurrence(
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

  static CalendarDay _later(CalendarDay a, CalendarDay b) =>
      a.daysUntil(b) > 0 ? b : a;
}
