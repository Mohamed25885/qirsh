import 'package:drift/drift.dart';

import 'database.dart';
import 'tables.dart';

class CategoriesRepository {
  CategoriesRepository(this._db);

  final AppDatabase _db;

  /// Every Category: built-in ones first in their seeded order, then the
  /// user's own.
  Stream<List<Category>> watchAll() =>
      (_db.select(_db.categories)..where((c) => c.deleted.not())).watch().map(
        (all) => all..sort((a, b) => _rank(a).compareTo(_rank(b))),
      );

  static int _rank(Category c) {
    final i = builtInCategories.indexOf(c.builtIn ?? '');
    return i == -1 ? builtInCategories.length : i;
  }
}
