import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/providers.dart';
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

  test(
    'user Categories are listed by name and an empty name is refused',
    () async {
      final c = makeContainer();
      final repo = c.read(categoriesRepositoryProvider);
      await repo.add('Zoo');
      await repo.add('Books');
      expect(() => repo.add('   '), throwsArgumentError);
      final all = await latest(c, categoriesProvider.future);
      expect(all.skip(12).map((x) => x.name), ['Books', 'Zoo']);
    },
  );

  test('adding a Category that exists returns it', () async {
    final c = makeContainer();
    final repo = c.read(categoriesRepositoryProvider);
    final a = await repo.add('Pets');
    expect(await repo.add('pets'), a);
    expect((await latest(c, categoriesProvider.future)).length, 13);
  });

  test(
    'a Tag has the same id on every device, and adding twice is one Tag',
    () async {
      final a = makeContainer(), b = makeContainer();
      final id = await a.read(tagsRepositoryProvider).add(' Work ');
      expect(await b.read(tagsRepositoryProvider).add('work'), id);
      expect(await a.read(tagsRepositoryProvider).add('WORK'), id);
      final tags = await latest(a, tagsProvider.future);
      expect(tags.map((t) => t.name), ['Work']);
      expect(
        () => a.read(tagsRepositoryProvider).add(' '),
        throwsArgumentError,
      );
    },
  );
}
