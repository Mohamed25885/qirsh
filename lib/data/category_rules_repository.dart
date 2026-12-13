import 'package:drift/drift.dart';

import '../domain/hlc.dart';
import 'database.dart';
import 'tables.dart';

/// The Category corrections quick entry remembers (ADR 0021).
class CategoryRulesRepository {
  CategoryRulesRepository(this._db, this._hlc);

  final AppDatabase _db;
  final HlcClock _hlc;

  /// The Category id to suggest, by keyword.
  Stream<Map<String, String>> watchAll() =>
      (_db.select(_db.categoryRules)..where((r) => r.deleted.not()))
          .watch()
          .map((rules) => {for (final r in rules) r.keyword: r.categoryId});

  /// From now on, [keyword] suggests [categoryId]. A keyword has one rule, so
  /// teaching it again replaces the Category.
  Future<void> remember(String keyword, String categoryId) => _db
      .into(_db.categoryRules)
      .insertOnConflictUpdate(
        CategoryRulesCompanion.insert(
          id: stableId('categoryRule/$keyword'),
          hlc: _hlc.stamp(),
          keyword: keyword,
          categoryId: categoryId,
        ),
      );
}
