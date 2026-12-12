import 'package:drift/drift.dart';

import 'database.dart';
import 'tables.dart';

class CategoriesRepository {
  CategoriesRepository(this._db);

  final AppDatabase _db;

  /// Every Category, in the seeded order. Only built-in Categories exist
  /// so far.
  // shortcut: assumes every row is built-in (builtIn non-null); revisit when
  // #6 lets users add Categories.
  Stream<List<Category>> watchAll() =>
      (_db.select(_db.categories)..where((c) => c.deleted.not())).watch().map(
        (all) => all
          ..sort(
            (a, b) => builtInCategories
                .indexOf(a.builtIn!)
                .compareTo(builtInCategories.indexOf(b.builtIn!)),
          ),
      );
}
