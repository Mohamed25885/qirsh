import 'package:drift/drift.dart';

import '../domain/hlc.dart';
import 'database.dart';
import 'tables.dart';

class TagsRepository {
  TagsRepository(this._db, this._hlc);

  final AppDatabase _db;
  final HlcClock _hlc;

  /// Every Tag, by name.
  Stream<List<Tag>> watchAll() =>
      (_db.select(_db.tags)
            ..where((t) => t.deleted.not())
            ..orderBy([(t) => OrderingTerm(expression: t.name.lower())]))
          .watch();

  /// Adds a Tag and returns its id. Its id comes from its lower-cased name, so
  /// adding one that exists changes nothing and returns the same id
  /// (ADR 0018).
  Future<String> add(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw ArgumentError.value(name, 'name');
    final id = stableId('tag/${trimmed.toLowerCase()}');
    await _db
        .into(_db.tags)
        .insert(
          TagsCompanion.insert(id: id, hlc: _hlc.stamp(), name: trimmed),
          mode: InsertMode.insertOrIgnore,
        );
    return id;
  }
}
