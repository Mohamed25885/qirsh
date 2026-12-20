import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../domain/hlc.dart';
import '../domain/budget.dart';
import 'database.dart';
import 'ordered_records.dart';
import 'tables.dart' show confirmedStatusSql;

/// What makes two Tag names the same: trimmed, inner whitespace collapsed to
/// one space, lower-cased (ADR 0018).
String tagNameKey(String name) =>
    name.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

/// The Tags in the user's own order (ADR 0018). A Tag has a name and a colour,
/// no icon. Every change stamps it with a new HLC.
class TagsRepository {
  TagsRepository(this._db, this._hlc)
    : _order = OrderedRecords(_db, _hlc, _db.tags);

  final AppDatabase _db;
  final HlcClock _hlc;
  final OrderedRecords _order;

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
  Stream<Map<String, int>> watchEntryCounts() => OrderedRecords.watchCounts(
    _db,
    'SELECT et.tag_id AS id, count(*) AS n FROM entry_tags et '
    'JOIN entries e ON e.id = et.entry_id WHERE e.deleted = 0 '
    'GROUP BY et.tag_id',
    {_db.entries, _db.entryTags},
  );

  /// The ids of the (up to [limit]) Tags most often used on the confirmed,
  /// live Entries of [categoryId], most used first; ties keep the user's
  /// order. Pending and deleted Entries and deleted Tags count for nothing.
  Stream<List<String>> watchTopTagIds(String categoryId, {int limit = 4}) => _db
      .customSelect(
        'SELECT et.tag_id AS id FROM entry_tags et '
        'JOIN entries e ON e.id = et.entry_id '
        'JOIN tags t ON t.id = et.tag_id '
        'WHERE e.category_id = ? AND e.deleted = 0 AND t.deleted = 0 '
        'AND e.status = $confirmedStatusSql '
        'GROUP BY et.tag_id ORDER BY count(*) DESC, t.sort_order, t.id LIMIT ?',
        variables: [Variable.withString(categoryId), Variable.withInt(limit)],
        readsFrom: {_db.entries, _db.entryTags, _db.tags},
      )
      .watch()
      .map((rows) => [for (final r in rows) r.read<String>('id')]);

  /// Adds a Tag at the end of the order and returns its id: a random UUID,
  /// never derived from the name. A name this phone already has (by [tagNameKey])
  /// returns that Tag; the same name added on two phones is two Tags until the user merges them (ADR 0018).
  Future<String> add(String name, {int? colour}) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw ArgumentError.value(name, 'name');
    OrderedRecords.checkColour(colour);
    final key = tagNameKey(trimmed);
    final live = await (_db.select(
      _db.tags,
    )..where((t) => t.deleted.not())).get();
    for (final t in live) {
      if (tagNameKey(t.name) == key) return t.id;
    }
    final id = const Uuid().v4();
    await _db
        .into(_db.tags)
        .insert(
          TagsCompanion.insert(
            id: id,
            hlc: _hlc.stamp(),
            name: trimmed,
            colour: Value(colour),
            sortOrder: Value(await _order.nextSortOrder()),
          ),
        );
    return id;
  }

  /// Changes the fields given and stamps the Tag.
  Future<void> update(String id, {String? name, int? colour}) async {
    final trimmed = name?.trim();
    if (trimmed != null && trimmed.isEmpty) {
      throw ArgumentError.value(name, 'name');
    }
    OrderedRecords.checkColour(colour);
    await (_db.update(_db.tags)..where((t) => t.id.equals(id))).write(
      TagsCompanion(
        hlc: Value(_hlc.stamp()),
        name: Value.absentIfNull(trimmed),
        colour: Value.absentIfNull(colour),
      ),
    );
  }

  /// Puts them in [orderedIds]' order; only those that moved are stamped.
  Future<void> reorder(List<String> orderedIds) => _order.reorder(orderedIds);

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
      _db.transaction(() async {
        await (_db.update(_db.tags)..where((t) => t.id.equals(id))).write(
          TagsCompanion(hlc: Value(_hlc.stamp()), deleted: const Value(true)),
        );
        // Its Tag Limit goes with it (ADR 0037).
        await (_db.update(_db.limits)..where(
              (l) =>
                  l.kind.equalsValue(LimitKind.tag) &
                  l.targetId.equals(id) &
                  l.deleted.not(),
            ))
            .write(
              LimitsCompanion(
                deleted: const Value(true),
                hlc: Value(_hlc.stamp()),
              ),
            );
      });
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
