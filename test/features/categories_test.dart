import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/domain/coverage.dart';
import 'package:qirsh/features/entries/category_display.dart';
import 'package:qirsh/features/entries/entries_providers.dart';

import '../helpers.dart';

void main() {
  test('the 12 built-in Categories are there from first launch', () async {
    final categories = await latest(makeContainer(), categoriesProvider.future);
    expect(categories.map((c) => c.builtIn), [
      'food',
      'groceries',
      'transport',
      'lodging',
      'shopping',
      'bills_utilities',
      'health',
      'entertainment',
      'travel_activities',
      'fees',
      'gifts',
      'other',
    ]);
  });

  test(
    'built-in Categories have fixed ids, the same on every device',
    () async {
      final a = await latest(makeContainer(), categoriesProvider.future);
      final b = await latest(makeContainer(), categoriesProvider.future);
      expect(b.map((c) => c.id), a.map((c) => c.id));
      // Pinned: changing a key or the namespace would split records across
      // devices (ADR 0009).
      String idOf(String key) => a.singleWhere((c) => c.builtIn == key).id;
      expect(idOf('food'), '385f3b6f-70c9-536a-8bd7-f2f08701d45f');
      expect(idOf('lodging'), '9298b1eb-16b7-5edd-bc70-4fb7d9a87ef8');
    },
  );

  test('only Lodging counts Nights by default', () async {
    final all = await latest(makeContainer(), categoriesProvider.future);
    for (final c in all) {
      expect(
        c.defaultCoverageUnit,
        c.builtIn == 'lodging' ? CoverageUnit.nights : CoverageUnit.days,
      );
    }
    // No Category picked yet.
    expect(categoryById(all, null).defaultCoverageUnit, CoverageUnit.days);
  });
}
