import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../domain/hlc.dart';
import 'database.dart';
import 'tables.dart';

class CategoriesRepository {
  CategoriesRepository(this._db, this._hlc);

  final AppDatabase _db;
  final HlcClock _hlc;

  /// Every Category: the built-in ones in their seeded order, then the ones
  /// the user added, by name (ADR 0018).
  Stream<List<Category>> watchAll() =>
      (_db.select(_db.categories)..where((c) => c.deleted.not())).watch().map((
        all,
      ) {
        int rank(Category c) => c.builtIn == null
            ? builtInCategories.length
            : builtInCategories.indexOf(c.builtIn!);
        return all..sort((a, b) {
          final byRank = rank(a).compareTo(rank(b));
          return byRank != 0
              ? byRank
              : (a.name ?? '').toLowerCase().compareTo(
                  (b.name ?? '').toLowerCase(),
                );
        });
      });

  /// Adds a Category the user names, and returns its id. A name that is
  /// already a user Category (ignoring case) returns that one instead.
  Future<String> add(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw ArgumentError.value(name, 'name');
    final existing =
        await (_db.select(_db.categories)..where(
              (c) =>
                  c.deleted.not() &
                  c.name.isNotNull() &
                  c.name.lower().equals(trimmed.toLowerCase()),
            ))
            .getSingleOrNull();
    if (existing != null) return existing.id;
    final id = const Uuid().v4();
    await _db
        .into(_db.categories)
        .insert(
          CategoriesCompanion.insert(
            id: id,
            hlc: _hlc.stamp(),
            name: Value(trimmed),
          ),
        );
    return id;
  }
}
