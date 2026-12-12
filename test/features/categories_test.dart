import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/features/entries/entries_providers.dart';

import '../helpers.dart';

void main() {
  test('built-in Categories are there from first launch', () async {
    final categories = await latest(makeContainer(), categoriesProvider.future);
    expect(categories.map((c) => c.builtIn), [
      'food',
      'transport',
      'lodging',
      'shopping',
      'bills',
      'other',
    ]);
  });

  test('built-in Categories have the same ids on every device', () async {
    final a = await latest(makeContainer(), categoriesProvider.future);
    final b = await latest(makeContainer(), categoriesProvider.future);
    expect(b.map((c) => c.id), a.map((c) => c.id));
  });
}
