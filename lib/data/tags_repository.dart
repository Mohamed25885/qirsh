import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../domain/hlc.dart';
import 'database.dart';
import 'tables.dart';

/// The Tags in the user's own order (ADR 0018). A Tag has a name and a colour,
/// no icon. Every change stamps it with a new HLC.
class TagsRepository {
  TagsRepository(this._db, this._hlc);

  final AppDatabase _db;
  final HlcClock _hlc;

  /// Every Tag in the user's order.
  Stream<List<Tag>> watchAll() =>
      (_db.select(_db.tags)
            ..where((t) => t.deleted.not())
            ..orderBy([
              (t) => OrderingTerm(expression: t.sortOrder),
              (t) => OrderingTerm(expression: t.name.lower()),
              (t) => OrderingTerm(expression: t.id),
            ]))
          .watch();

  /// How many live Entries carry each Tag, by Tag id.
  Stream<Map<String, int>> watchEntryCounts() => _db
      .customSelect(
        'SELECT et.tag_id AS id, count(*) AS n FROM entry_tags et '
        'JOIN entries e ON e.id = et.entry_id WHERE e.deleted = 0 '
        'GROUP BY et.tag_id',
        readsFrom: {_db.entries, _db.entryTags},
      )
      .watch()
      .map(
        (rows) => {
          for (final r in rows) r.read<String>('id'): r.read<int>('n'),
        },
      );

  /// Adds a Tag at the end of the order and returns its id: a random UUID,
  /// never derived from the name. A name this phone already has (ignoring
  /// case) returns that Tag; the same name added on two phones is two Tags
  /// until the user merges them (ADR 0018).
  Future<String> add(String name, {int? colour}) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw ArgumentError.value(name, 'name');
    _check(colour);
    final existing =
        await (_db.select(_db.tags)..where(
              (t) =>
                  t.deleted.not() &
                  t.name.lower().equals(trimmed.toLowerCase()),
            ))
            .get();
    if (existing.isNotEmpty) return existing.first.id;
    final last = await _db
        .customSelect('SELECT max(sort_order) AS m FROM tags')
        .getSingle();
    final id = const Uuid().v4();
    await _db
        .into(_db.tags)
        .insert(
          TagsCompanion.insert(
            id: id,
            hlc: _hlc.stamp(),
            name: trimmed,
            colour: Value(colour),
            sortOrder: Value((last.read<int?>('m') ?? -1) + 1),
          ),
        );
    return id;
  }

  static void _check(int? colour) {
    if (colour != null && !categoryColourValues.contains(colour)) {
      throw ArgumentError.value(colour, 'colour', 'Not one of the 12 swatches');
    }
  }

  /// Changes the fields given and stamps the Tag.
  Future<void> update(String id, {String? name, int? colour}) async {
    final trimmed = name?.trim();
    if (trimmed != null && trimmed.isEmpty) {
      throw ArgumentError.value(name, 'name');
    }
    _check(colour);
    await (_db.update(_db.tags)..where((t) => t.id.equals(id))).write(
      TagsCompanion(
        hlc: Value(_hlc.stamp()),
        name: Value.absentIfNull(trimmed),
        colour: Value.absentIfNull(colour),
      ),
    );
  }

  /// Puts the Tags in [orderedIds]' order. Only those whose place changed are
  /// stamped.
  Future<void> reorder(List<String> orderedIds) => _db.transaction(() async {
    final rows = {
      for (final t in await (_db.select(
        _db.tags,
      )..where((t) => t.id.isIn(orderedIds))).get())
        t.id: t,
    };
    for (final (i, id) in orderedIds.indexed) {
      final row = rows[id];
      if (row == null || row.sortOrder == i) continue;
      await (_db.update(_db.tags)..where((t) => t.id.equals(id))).write(
        TagsCompanion(hlc: Value(_hlc.stamp()), sortOrder: Value(i)),
      );
    }
  });

  /// Deletes a Tag: it comes off every Entry, which stay. Each of those
  /// Entries gets a new stamp, because its Tags are part of its record.
  Future<void> delete(String id) => _db.transaction(() async {
    await _takeOffEntries(id);
    await _markDeleted(id);
  });

  /// Moves every Entry of [remove] onto [keep] and deletes [remove].
  Future<void> merge({required String keep, required String remove}) {
    if (keep == remove) throw ArgumentError.value(remove, 'remove', 'Same');
    return _db.transaction(() async {
      for (final entry in await _entriesOf(remove)) {
        await _db
            .into(_db.entryTags)
            .insert(
              EntryTagsCompanion.insert(entryId: entry, tagId: keep),
              mode: InsertMode.insertOrIgnore,
            );
      }
      await _takeOffEntries(remove);
      await _markDeleted(remove);
    });
  }

  Future<List<String>> _entriesOf(String tagId) async => [
    for (final r in await (_db.select(
      _db.entryTags,
    )..where((t) => t.tagId.equals(tagId))).get())
      r.entryId,
  ];

  Future<void> _takeOffEntries(String tagId) async {
    final entries = await _entriesOf(tagId);
    await (_db.update(_db.entries)..where((e) => e.id.isIn(entries))).write(
      EntriesCompanion(hlc: Value(_hlc.stamp())),
    );
    await (_db.delete(_db.entryTags)..where((t) => t.tagId.equals(tagId))).go();
  }

  Future<void> _markDeleted(String id) =>
      (_db.update(_db.tags)..where((t) => t.id.equals(id))).write(
        TagsCompanion(hlc: Value(_hlc.stamp()), deleted: const Value(true)),
      );
}

/// The groups of two or more Tags that share a name (ignoring case and
/// surrounding spaces), each in the user's order, for the Merge banner.
List<List<Tag>> duplicateTags(List<Tag> tags) {
  final groups = <String, List<Tag>>{};
  for (final t in tags) {
    groups.putIfAbsent(t.name.trim().toLowerCase(), () => []).add(t);
  }
  return [
    for (final g in groups.values)
      if (g.length > 1) g,
  ];
}
