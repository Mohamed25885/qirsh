import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/data/tags_repository.dart';
import 'package:qirsh/features/entries/entries_providers.dart';

import '../helpers.dart';

void main() {
  test(
    'a user Category has a name, and lists after the built-in ones',
    () async {
      final c = makeContainer();
      final id = await c.read(categoriesRepositoryProvider).add('  Pets ');
      final all = await latest(c, categoriesProvider.future);
      expect(all.length, 13);
      expect(all.last.id, id);
      expect(all.last.builtIn, isNull);
      expect(all.last.name, 'Pets');
      // The built-in ones keep their seeded order, and have no name column.
      expect(all.first.builtIn, 'food');
      expect(all.first.name, isNull);
    },
  );

  test('user Categories are listed in the order they were added and an empty '
      'name is refused', () async {
    final c = makeContainer();
    final repo = c.read(categoriesRepositoryProvider);
    await repo.add('Zoo');
    await repo.add('Books');
    expect(() => repo.add('   '), throwsArgumentError);
    final all = await latest(c, categoriesProvider.future);
    expect(all.skip(12).map((x) => x.name), ['Zoo', 'Books']);
  });

  test('adding a Category that exists returns it', () async {
    final c = makeContainer();
    final repo = c.read(categoriesRepositoryProvider);
    final a = await repo.add('Pets');
    expect(await repo.add('pets'), a);
    expect((await latest(c, categoriesProvider.future)).length, 13);
  });

  test(
    'Tag names match after trimming, collapsing spaces and ignoring case',
    () async {
      final c = makeContainer();
      final id = await c.read(tagsRepositoryProvider).add('a  b');
      expect(await c.read(tagsRepositoryProvider).add(' A b '), id);
      expect(tagNameKey('a \t b'), tagNameKey('A B'));
    },
  );

  test('adding a Tag twice is one Tag', () async {
    final c = makeContainer();
    final id = await c.read(tagsRepositoryProvider).add(' Work ');
    expect(await c.read(tagsRepositoryProvider).add('WORK'), id);
    final tags = await latest(c, tagsProvider.future);
    expect(tags.map((t) => t.name), ['Work']);
    expect(() => c.read(tagsRepositoryProvider).add(' '), throwsArgumentError);
  });
}
