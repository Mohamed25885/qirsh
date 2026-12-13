import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../domain/hlc.dart';
import 'database.dart';
import 'tables.dart';

/// The Categories, built-in ones included, in the user's own order
/// (ADR 0018). Every change stamps the Category with a new HLC, since the
/// name, colour, icon and order are synced.
class CategoriesRepository {
  CategoriesRepository(this._db, this._hlc);

  final AppDatabase _db;
  final HlcClock _hlc;

  /// Every Category in the user's order: the Add Expense grid (ADR 0018).
  Stream<List<Category>> watchAll() =>
      (_db.select(_db.categories)
            ..where((c) => c.deleted.not())
            ..orderBy([
              (c) => OrderingTerm(expression: c.sortOrder),
              (c) => OrderingTerm(expression: c.id),
            ]))
          .watch();

  /// How many live Entries each Category has, by Category id.
  Stream<Map<String, int>> watchEntryCounts() => _db
      .customSelect(
        'SELECT category_id AS id, count(*) AS n FROM entries '
        'WHERE deleted = 0 AND category_id IS NOT NULL GROUP BY category_id',
        readsFrom: {_db.entries},
      )
      .watch()
      .map(
        (rows) => {
          for (final r in rows) r.read<String>('id'): r.read<int>('n'),
        },
      );

  /// Adds a Category the user names, at the end of the order, and returns its
  /// id. A name that is already a user Category (ignoring case) returns that
  /// one instead.
  Future<String> add(String name, {int? colour, String? icon}) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw ArgumentError.value(name, 'name');
    _check(colour, icon);
    final existing =
        await (_db.select(_db.categories)..where(
              (c) =>
                  c.deleted.not() &
                  c.name.isNotNull() &
                  c.name.lower().equals(trimmed.toLowerCase()),
            ))
            .getSingleOrNull();
    if (existing != null) return existing.id;
    final last = await _db
        .customSelect('SELECT max(sort_order) AS m FROM categories')
        .getSingle();
    final id = const Uuid().v4();
    await _db
        .into(_db.categories)
        .insert(
          CategoriesCompanion.insert(
            id: id,
            hlc: _hlc.stamp(),
            name: Value(trimmed),
            colour: Value(colour),
            icon: Value(icon),
            sortOrder: Value((last.read<int?>('m') ?? -1) + 1),
          ),
        );
    return id;
  }

  static void _check(int? colour, String? icon) {
    if (colour != null && !categoryColourValues.contains(colour)) {
      throw ArgumentError.value(colour, 'colour', 'Not one of the 12 swatches');
    }
    if (icon != null && !categoryIconKeys.contains(icon)) {
      throw ArgumentError.value(icon, 'icon', 'Not one of the 24 icons');
    }
  }

  /// Changes the fields given and stamps the Category. A built-in Category
  /// keeps its id and key; a name here replaces its translated one.
  Future<void> update(
    String id, {
    String? name,
    int? colour,
    String? icon,
  }) async {
    final trimmed = name?.trim();
    if (trimmed != null && trimmed.isEmpty) {
      throw ArgumentError.value(name, 'name');
    }
    _check(colour, icon);
    await (_db.update(_db.categories)..where((c) => c.id.equals(id))).write(
      CategoriesCompanion(
        hlc: Value(_hlc.stamp()),
        name: Value.absentIfNull(trimmed),
        colour: Value.absentIfNull(colour),
        icon: Value.absentIfNull(icon),
      ),
    );
  }

  /// Puts the Categories in [orderedIds]' order. Only those whose place
  /// changed are stamped.
  Future<void> reorder(List<String> orderedIds) => _db.transaction(() async {
    final rows = {
      for (final c in await (_db.select(
        _db.categories,
      )..where((c) => c.id.isIn(orderedIds))).get())
        c.id: c,
    };
    for (final (i, id) in orderedIds.indexed) {
      final row = rows[id];
      if (row == null || row.sortOrder == i) continue;
      await (_db.update(_db.categories)..where((c) => c.id.equals(id))).write(
        CategoriesCompanion(hlc: Value(_hlc.stamp()), sortOrder: Value(i)),
      );
    }
  });

  /// Deletes a Category. Its Entries (the recently deleted ones too) and the
  /// quick-entry rules and Recurring Rules that use it move to [moveTo] first,
  /// so no Entry is ever left without a Category. It has no Category Limit
  /// yet; one will be removed here with it (#15).
  Future<void> delete(String id, {required String moveTo}) async {
    if (moveTo == id) throw ArgumentError.value(moveTo, 'moveTo', 'Same');
    await _db.transaction(() async {
      final target = await (_db.select(
        _db.categories,
      )..where((c) => c.id.equals(moveTo) & c.deleted.not())).getSingleOrNull();
      if (target == null) {
        throw ArgumentError.value(moveTo, 'moveTo', 'No such Category');
      }
      final stamp = _hlc.stamp();
      await (_db.update(
        _db.entries,
      )..where((e) => e.categoryId.equals(id))).write(
        EntriesCompanion(categoryId: Value(moveTo), hlc: Value(stamp)),
      );
      await (_db.update(
        _db.categoryRules,
      )..where((r) => r.categoryId.equals(id))).write(
        CategoryRulesCompanion(categoryId: Value(moveTo), hlc: Value(stamp)),
      );
      await (_db.update(
        _db.recurringRules,
      )..where((r) => r.categoryId.equals(id))).write(
        RecurringRulesCompanion(categoryId: Value(moveTo), hlc: Value(stamp)),
      );
      await (_db.update(_db.categories)..where((c) => c.id.equals(id))).write(
        CategoriesCompanion(
          hlc: Value(_hlc.stamp()),
          deleted: const Value(true),
        ),
      );
    });
  }
}
