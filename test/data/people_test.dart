import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/bill_split.dart';
import 'package:qirsh/domain/calendar_day.dart';

import '../helpers.dart';

void main() {
  test(
    'a name is one Person, and who was split with last comes first',
    () async {
      final repo = makeContainer().read(peopleRepositoryProvider);
      final omar = await repo.named('  Omar ');
      final sara = await repo.named('Sara  Ali');
      expect((omar.name, sara.name), ('Omar', 'Sara Ali'));
      expect(await repo.named('omar'), omar);
      expect(await repo.watchAll().first, [sara, omar]);
      await repo.splitWith([omar.id]);
      expect(await repo.watchAll().first, [omar, sara]);
      await expectLater(repo.named(' '), throwsArgumentError);
    },
  );

  test('one unfinished Bill Split is kept until it is discarded', () async {
    final repo = makeContainer().read(billDraftRepositoryProvider);
    expect(await repo.read(), isNull);
    final split = BillSplit.start(
      currency: 'EGP',
      day: CalendarDay(2026, 12, 19),
    );
    await repo.save(split);
    await repo.save(split.copyWith(title: 'Abou Tarek'));
    expect((await repo.read())!.title, 'Abou Tarek');
    await repo.discard();
    expect(await repo.read(), isNull);
  });
}
