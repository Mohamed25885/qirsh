import 'package:drift/drift.dart';

import '../domain/hlc.dart';
import 'database.dart';
import 'tables.dart';

/// What the Categories and Tags repositories share (ADR 0018): the user's
/// order, the colour check and the Entry counts. [_table] has `id`, `hlc` and
/// `sort_order` columns.
class OrderedRecords {
  OrderedRecords(this._db, this._hlc, this._table);

  final AppDatabase _db;
  final HlcClock _hlc;
  final TableInfo<Table, Object?> _table;

  String get _name => _table.actualTableName;

  /// The place after the last one, for a record added at the end.
  Future<int> nextSortOrder() async {
    final last = await _db
        .customSelect('SELECT max(sort_order) AS m FROM $_name')
        .getSingle();
    return (last.read<int?>('m') ?? -1) + 1;
  }

  /// Puts the records in [orderedIds]' order. Only those whose place changed
  /// are stamped.
  Future<void> reorder(List<String> orderedIds) => _db.transaction(() async {
    final marks = List.filled(orderedIds.length, '?').join(',');
    final rows = {
      for (final r
          in await _db
              .customSelect(
                'SELECT id, sort_order FROM $_name WHERE id IN ($marks)',
                variables: [
                  for (final id in orderedIds) Variable.withString(id),
                ],
              )
              .get())
        r.read<String>('id'): r.read<int>('sort_order'),
    };
    for (final (i, id) in orderedIds.indexed) {
      if (rows[id] == null || rows[id] == i) continue;
      await _db.customUpdate(
        'UPDATE $_name SET hlc = ?, sort_order = ? WHERE id = ?',
        variables: [
          Variable.withString(_hlc.stamp()),
          Variable.withInt(i),
          Variable.withString(id),
        ],
        updates: {_table},
        updateKind: UpdateKind.update,
      );
    }
  });

  /// Throws unless [colour] is null or one of the swatches.
  static void checkColour(int? colour) {
    if (colour != null && !swatchColourValues.contains(colour)) {
      throw ArgumentError.value(colour, 'colour', 'Not one of the swatches');
    }
  }

  /// Runs [sql], which selects `id` and a count `n`, and keeps the counts by
  /// id; [reads] are the tables it reads.
  static Stream<Map<String, int>> watchCounts(
    AppDatabase db,
    String sql,
    Set<TableInfo<Table, Object?>> reads,
  ) => db
      .customSelect(sql, readsFrom: reads)
      .watch()
      .map(
        (rows) => {
          for (final r in rows) r.read<String>('id'): r.read<int>('n'),
        },
      );
}
