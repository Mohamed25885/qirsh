import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../domain/entry.dart';
import '../domain/hlc.dart';
import '../domain/merge.dart';
import 'database.dart';
import 'installments_repository.dart';
import 'recurring_repository.dart';
import 'tables.dart';

/// One phone's whole version of a record: its row, and for an Entry the rows
/// that belong to it. [row] is null for a purged Entry's Delete Marker.
class MergeRecord {
  const MergeRecord(this.table, this.id, this.hlc, this.row, this.parts);

  factory MergeRecord.fromJson(String text) {
    final json = jsonDecode(text) as Map<String, dynamic>;
    return MergeRecord(
      json['table'] as String,
      json['id'] as String,
      json['hlc'] as String,
      json['row'] as Map<String, dynamic>?,
      {
        for (final MapEntry(:key, :value)
            in (json['parts'] as Map<String, dynamic>).entries)
          key: (value as List).cast<Map<String, dynamic>>(),
      },
    );
  }

  /// The table's name in the database.
  final String table;
  final String id;
  final String hlc;
  final Map<String, Object?>? row;

  /// An Entry's own rows by table: its Legs and Tags, and the Installment or
  /// fee payment it made.
  final Map<String, List<Map<String, Object?>>> parts;

  bool get deleted => row == null || row!['deleted'] == 1;

  String toJson() => jsonEncode({
    'table': table,
    'id': id,
    'hlc': hlc,
    'row': row,
    'parts': parts,
  });

  /// Columns that aren't a difference to the user: how a record is stored,
  /// and an order or a default wallet that the phones settle by themselves.
  static const silent = {'hlc', 'sort_order', 'is_default'};

  RecordVersion get version => RecordVersion(
    hlc: hlc,
    deleted: deleted,
    confirmed: table == 'entries' && row != null
        ? row!['status'] == EntryStatus.confirmed.name
        : null,
    content: jsonEncode([
      _comparable(row, silent),
      for (final MapEntry(:key, :value) in parts.entries)
        [
          key,
          [
            for (final part in value)
              jsonEncode(_comparable(part, const {'id', 'hlc'})),
          ]..sort(),
        ],
    ]),
  );

  static Object? _comparable(Map<String, Object?>? row, Set<String> without) =>
      row == null
      ? null
      : [
          for (final column in row.keys.toList()..sort())
            if (!without.contains(column)) [column, row[column]],
        ];
}

/// A Conflict waiting for the user: this phone's version, which is in use
/// until they pick, and the other one.
typedef RecordConflict = ({MergeRecord here, MergeRecord there});

/// What a Merge did: how many records changed here, and how many Conflicts it
/// left to review.
typedef MergeResult = ({int changed, int conflicts});

/// Runs the Merge (ADR 0007, 0044): for a Merge Import now, for sync later.
class MergeRepository {
  MergeRepository(this._db, this._hlc, this._installments, this._recurring);

  final AppDatabase _db;
  final HlcClock _hlc;
  final InstallmentsRepository _installments;
  final RecurringRepository _recurring;

  /// The rows that belong to an Entry, by table. A payment made from outside
  /// Qirsh has no Entry and is a record of its own.
  static const _parts = {
    'legs',
    'entry_tags',
    'installment_payments',
    'installment_fee_payments',
  };

  /// The records the user never sees as such: these never ask.
  static const _quiet = {
    'category_rules',
    'people',
    'installment_payments',
    'installment_fee_payments',
  };

  Iterable<String> get _tables => [
    for (final t in _db.allTables)
      if (t is SyncRecord && t.actualTableName != 'delete_markers')
        t.actualTableName,
  ];

  /// Merges the database attached as [other], all or nothing. Running it
  /// twice changes nothing more.
  Future<MergeResult> merge(String other, ConflictPolicy policy) async {
    final result = await _db.transaction(() async {
      await _db.customStatement('PRAGMA defer_foreign_keys = ON');
      final here = await _records('main');
      final there = await _records(other);
      final seenThere = await _seen(other);
      final own = await _seen('main');
      final seenHere = SeenStamps({...own.newest, _hlc.node: _hlc.stamp()});
      final waiting = {
        for (final c in await _db.select(_db.mergeConflicts).get()) c.id: c.hlc,
      };
      final waitingThere = {
        for (final r in await _rows(other, 'merge_conflicts'))
          r['id']! as String: MergeRecord.fromJson(r['version']! as String),
      };
      var changed = 0;
      for (final MapEntry(key: id, value: theirs) in there.entries) {
        final mine = here[id];
        final asked = waiting[id];
        // Still waiting for the user, and nothing new about it.
        if (asked != null && theirs.hlc.compareTo(asked) <= 0) continue;
        final choice = mine == null
            ? MergeChoice.take
            : mergeRecord(
                here: mine.version,
                there: theirs.version,
                seenHere: seenHere,
                seenThere: seenThere,
                policy: policy,
                canAsk: !_quiet.contains(theirs.table),
                waitsThere: waitingThere[id]?.hlc == mine.hlc,
              );
        if (choice == MergeChoice.ask) {
          await _wait(theirs);
          waiting[id] = theirs.hlc;
          continue;
        }
        if (choice == MergeChoice.keep) continue;
        if (asked != null) {
          await _forget(id);
          waiting.remove(id);
        }
        await _write(theirs);
        // A deleted record this phone never had is nothing new to the user,
        // and neither is one change the phones only repaired differently.
        if (mine == null
            ? !theirs.deleted
            : mine.hlc != theirs.hlc && !_sameToUser(mine, theirs)) {
          changed++;
        }
      }
      // What waits for an answer on the other phone wasn't settled there, so
      // this phone settles it too, by its own policy.
      for (final MapEntry(key: id, value: version) in waitingThere.entries) {
        if (waiting.containsKey(id) || seenHere.has(version.hlc)) continue;
        final mine = await _record(version);
        if (mine == null || _sameToUser(mine, version)) continue;
        final choice = mergeRecord(
          here: mine.version,
          there: version.version,
          seenHere: seenHere,
          seenThere: seenThere,
          policy: policy,
          waitsThere: true,
        );
        if (choice == MergeChoice.ask) {
          await _wait(version);
        } else if (choice == MergeChoice.take) {
          await _write(version);
          changed++;
        }
      }
      await _db.customStatement(
        'INSERT OR IGNORE INTO main.cached_rates (base, quote, day, rate) '
        'SELECT base, quote, day, rate FROM $other.cached_rates',
      );
      await _settle();
      await _keepClosings([...here.values, ...there.values]);
      for (final MapEntry(:key, :value) in (own + seenThere).newest.entries) {
        await _db
            .into(_db.mergeSeen)
            .insertOnConflictUpdate(
              MergeSeenCompanion.insert(node: key, hlc: value),
            );
      }
      final conflicts = (await _waiting()).length;
      return (changed: changed, conflicts: conflicts);
    });
    await observeNewest();
    await _syncPending();
    _db.notifyAll();
    return result;
  }

  /// Brings what the app made by itself in step with what came in: Pending
  /// Installments and fees with the payments, Pending occurrences with their
  /// rules. The Merge or the pick is saved by then, so a failure doesn't undo
  /// it.
  Future<void> _syncPending() async {
    for (final sync in [_installments.syncPending, _recurring.syncPending]) {
      try {
        await sync();
      } on Object catch (e) {
        debugPrint('Pending Entries after a Merge failed: $e');
      }
    }
  }

  /// Leaves [theirs] for the user to compare with this phone's version. One
  /// waits per record, the newest.
  Future<void> _wait(MergeRecord theirs) => _db
      .into(_db.mergeConflicts)
      .insertOnConflictUpdate(
        MergeConflictsCompanion.insert(
          id: theirs.id,
          hlc: theirs.hlc,
          version: theirs.toJson(),
        ),
      );

  static bool _sameToUser(MergeRecord a, MergeRecord b) =>
      a.deleted && b.deleted ||
      a.deleted == b.deleted && a.version.content == b.version.content;

  /// Makes every later change on this phone newer than all it has.
  Future<void> observeNewest() async {
    final newest = await _db
        .customSelect(
          'SELECT max(hlc) AS hlc FROM (${[
            for (final t in [..._tables, 'delete_markers', 'merge_seen', 'merge_conflicts']) 'SELECT max(hlc) AS hlc FROM $t',
          ].join(' UNION ALL ')})',
        )
        .getSingle();
    final stamp = newest.read<String?>('hlc');
    if (stamp != null) _hlc.observe(stamp);
  }

  /// The Conflicts to review, oldest change first, updating live.
  Stream<List<RecordConflict>> watchConflicts() => _db
      .customSelect(
        'SELECT 1 FROM merge_conflicts',
        readsFrom: {
          _db.mergeConflicts,
          for (final t in _db.allTables)
            if (t is SyncRecord) t,
        },
      )
      .watch()
      .asyncMap((_) => _waiting());

  Future<List<RecordConflict>> _waiting() async {
    final rows = await (_db.select(
      _db.mergeConflicts,
    )..orderBy([(c) => OrderingTerm.asc(c.hlc)])).get();
    final there = [for (final r in rows) MergeRecord.fromJson(r.version)];
    return [
      for (final t in there)
        if (await _record(t) case final here?)
          // Gone on both by now: nothing left to choose.
          if (!here.deleted || !t.deleted) (here: here, there: t),
    ];
  }

  /// Settles the Conflict about record [id] with one of the two versions. The
  /// pick is a change made now, so it wins on every phone.
  Future<void> resolve(String id, {required bool useOther}) async {
    await _db.transaction(() async {
      final waiting = await (_db.select(
        _db.mergeConflicts,
      )..where((c) => c.id.equals(id))).getSingleOrNull();
      if (waiting == null) return;
      await _db.customStatement('PRAGMA defer_foreign_keys = ON');
      final there = MergeRecord.fromJson(waiting.version);
      final here = (await _record(there))!;
      final picked = useOther ? there : here;
      final stamp = _hlc.stamp();
      await _write(
        MergeRecord(
          picked.table,
          id,
          stamp,
          picked.row == null ? null : {...picked.row!, 'hlc': stamp},
          {
            for (final MapEntry(:key, :value) in picked.parts.entries)
              key: [
                for (final part in value)
                  part.containsKey('hlc') ? {...part, 'hlc': stamp} : part,
              ],
          },
        ),
      );
      await _forget(id);
      await _settle();
      await _keepClosings([here, there]);
    });
    await _syncPending();
    _db.notifyAll();
  }

  /// A Goal used or stopped on one phone stays a Past Goal when a later change
  /// on the other (say, "Not now") won: how it ended is in only one of
  /// [versions] (ADR 0053).
  Future<void> _keepClosings(Iterable<MergeRecord> versions) async {
    for (final v in versions) {
      if (v.table != 'goals' || v.row?['closed_on'] == null) continue;
      final row = v.row!;
      await _db.customStatement(
        'UPDATE goals SET closed_on = ?, reached = ?, used_by_entry_id = ? '
        'WHERE id = ? AND closed_on IS NULL AND account_id IN '
        '(SELECT id FROM accounts WHERE deleted = 1)',
        [row['closed_on'], row['reached'], row['used_by_entry_id'], v.id],
      );
    }
  }

  Future<void> _forget(String id) =>
      (_db.delete(_db.mergeConflicts)..where((c) => c.id.equals(id))).go();

  Future<SeenStamps> _seen(String schema) async => SeenStamps({
    for (final r in await _rows(schema, 'merge_seen'))
      r['node']! as String: r['hlc']! as String,
  });

  Future<List<Map<String, Object?>>> _rows(
    String schema,
    String table, [
    String where = '',
    List<Variable> variables = const [],
  ]) async => [
    for (final r
        in await _db
            .customSelect(
              'SELECT * FROM $schema.$table $where',
              variables: variables,
            )
            .get())
      r.data,
  ];

  /// This phone's version of the record [other] is a version of.
  Future<MergeRecord?> _record(MergeRecord other) async =>
      (await _records('main', table: other.table, id: other.id))[other.id];

  /// Every record of [schema] by id, or only the one with [id] in [table].
  Future<Map<String, MergeRecord>> _records(
    String schema, {
    String? table,
    String? id,
  }) async {
    final variables = [if (id != null) Variable.withString(id)];
    final parts = <String, Map<String, List<Map<String, Object?>>>>{};
    if (table == null || table == 'entries') {
      for (final part in _parts) {
        for (final r in await _rows(
          schema,
          part,
          id == null ? 'WHERE entry_id IS NOT NULL' : 'WHERE entry_id = ?',
          variables,
        )) {
          ((parts[r['entry_id']! as String] ??= {})[part] ??= []).add(r);
        }
      }
    }
    MergeRecord record(String table, Map<String, Object?> r) {
      final id = r['id']! as String;
      return MergeRecord(
        table,
        id,
        r['hlc']! as String,
        r,
        table == 'entries' ? parts[id] ?? const {} : const {},
      );
    }

    final where = id == null ? '' : 'WHERE id = ?';
    return {
      if (table == null || table == 'entries')
        for (final r in await _rows(schema, 'delete_markers', where, variables))
          r['id']! as String: MergeRecord(
            'entries',
            r['id']! as String,
            r['hlc']! as String,
            null,
            const {},
          ),
      for (final t in table == null ? _tables : [table])
        for (final r in await _rows(schema, t, where, variables))
          if (!_parts.contains(t) || r['entry_id'] == null)
            r['id']! as String: record(t, r),
    };
  }

  /// Makes [record] this phone's version, its stamp included.
  Future<void> _write(MergeRecord record) async {
    final MergeRecord(:table, :id, :hlc, :row, :parts) = record;
    if (table == 'entries') {
      for (final part in _parts) {
        await _db.customStatement('DELETE FROM $part WHERE entry_id = ?', [id]);
      }
      if (row == null) {
        await _db.customStatement('DELETE FROM entries WHERE id = ?', [id]);
        await _insert('delete_markers', {'id': id, 'hlc': hlc, 'deleted': 1});
        return;
      }
      await _db.customStatement('DELETE FROM delete_markers WHERE id = ?', [
        id,
      ]);
    }
    await _insert(table, row!);
    for (final MapEntry(:key, :value) in parts.entries) {
      for (final part in value) {
        await _insert(key, part);
      }
    }
  }

  /// Inserts [row], or gives the row with its id these values. Never replaces
  /// it, which would break what refers to it.
  Future<void> _insert(
    String table,
    Map<String, Object?> row,
  ) => _db.customStatement(
    'INSERT INTO $table (${row.keys.join(', ')}) '
    'VALUES (${List.filled(row.length, '?').join(', ')})'
    '${row.containsKey('id') ? ' ON CONFLICT (id) DO UPDATE SET ${[for (final c in row.keys) '$c = excluded.$c'].join(', ')}' : ''}',
    row.values.toList(),
  );

  /// Repairs what two valid sets of records can break together, such as an
  /// Entry added to a Category the other phone deleted. Every phone works out
  /// the same repair from the same records, so nothing gets a new stamp.
  Future<void> _settle() async {
    // A Refund outlives the Expense it was linked to (ADR 0019).
    await _db.customStatement(
      'UPDATE entries SET refund_of_entry_id = NULL '
      'WHERE refund_of_entry_id IS NOT NULL '
      'AND refund_of_entry_id NOT IN (SELECT id FROM entries)',
    );
    // At least one Category stays, and what used a deleted one moves to
    // Other, or to the first (ADR 0018).
    await _db.customStatement(
      'UPDATE categories SET deleted = 0 WHERE built_in = \'other\' '
      'AND NOT EXISTS (SELECT 1 FROM categories WHERE deleted = 0)',
    );
    for (final table in ['entries', 'category_rules', 'recurring_rules']) {
      await _db.customStatement(
        'UPDATE $table SET category_id = (SELECT id FROM categories '
        "WHERE deleted = 0 ORDER BY built_in IS 'other' DESC, sort_order, id "
        'LIMIT 1) WHERE category_id IN '
        '(SELECT id FROM categories WHERE deleted = 1)',
      );
    }
    await _db.customStatement(
      'DELETE FROM entry_tags WHERE tag_id IN '
      '(SELECT id FROM tags WHERE deleted = 1)',
    );
    await _db.customStatement(
      'UPDATE limits SET deleted = 1 WHERE target_id IN '
      '(SELECT id FROM categories WHERE deleted = 1 '
      'UNION ALL SELECT id FROM tags WHERE deleted = 1)',
    );
    // An Account deleted on one phone while the other moved money in it holds
    // money again: it comes back, so the money stays in the totals (ADR 0015).
    await _db.customStatement(
      'UPDATE accounts SET deleted = 0 WHERE deleted = 1 AND '
      'opening_balance + (SELECT COALESCE(SUM(l.amount), 0) FROM legs l '
      'JOIN entries e ON e.id = l.entry_id WHERE l.account_id = accounts.id '
      'AND e.deleted = 0 AND e.status = $confirmedStatusSql) <> 0',
    );
    await _db.customStatement(
      'UPDATE debit_cards SET deleted = 1 WHERE bank_account_id IN '
      '(SELECT id FROM accounts WHERE deleted = 1)',
    );
    // One default Cash Wallet per currency (ADR 0036): the one picked last.
    final wallets = await _db
        .customSelect(
          'SELECT id, currency FROM accounts '
          "WHERE deleted = 0 AND type = 'cashWallet' "
          'ORDER BY is_default DESC, '
          'CASE is_default WHEN 1 THEN hlc END DESC, hlc, id',
        )
        .get();
    final defaults = <String, String>{};
    for (final w in wallets) {
      defaults.putIfAbsent(w.read<String>('currency'), () => w.read('id'));
    }
    for (final MapEntry(key: currency, value: id) in defaults.entries) {
      await _db.customStatement(
        "UPDATE accounts SET is_default = (id = ?) WHERE type = 'cashWallet' "
        'AND currency = ?',
        [id, currency],
      );
    }
  }
}
