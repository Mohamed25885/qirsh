import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/providers.dart';

import '../helpers.dart';

void main() {
  test('a corrected Category is remembered under its keyword', () async {
    final c = makeContainer();
    final repo = c.read(categoryRulesRepositoryProvider);
    final cats = await c.read(categoriesRepositoryProvider).watchAll().first;
    final groceries = cats[1].id, gifts = cats[10].id;
    expect(await repo.watchAll().first, isEmpty);

    await repo.remember('pho', groceries);
    expect(await repo.watchAll().first, {'pho': groceries});

    // Correcting it again replaces it: one record per keyword (ADR 0021).
    await repo.remember('pho', gifts);
    await repo.remember('coffee', gifts);
    expect(await repo.watchAll().first, {'pho': gifts, 'coffee': gifts});
  });

  test('the keyword is normalised, so every spelling is one rule', () async {
    final c = makeContainer();
    final repo = c.read(categoryRulesRepositoryProvider);
    final cats = await c.read(categoriesRepositoryProvider).watchAll().first;
    final groceries = cats[1].id, gifts = cats[10].id;

    await repo.remember('Pho', groceries);
    await repo.remember('pho', gifts);
    expect(await repo.watchAll().first, {'pho': gifts});

    // Arabic: diacritics and look-alike letters.
    await repo.remember('قَهْوة', groceries);
    await repo.remember('قهوه', gifts);
    expect(await repo.watchAll().first, {'pho': gifts, 'قهوه': gifts});
  });
}
