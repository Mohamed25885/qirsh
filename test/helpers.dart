import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/database.dart';
import 'package:qirsh/data/providers.dart';

const testKey =
    '00112233445566778899aabbccddeeff00112233445566778899aabbccddeeff';

/// A fake wall clock tests can move.
class FakeClock {
  DateTime now = DateTime.utc(2026, 12, 12, 9);
  DateTime call() => now;
}

/// The real providers and repositories on an in-memory encrypted database.
/// [overrides] swap in extra fakes, such as a counting repository.
ProviderContainer makeContainer({
  FakeClock? clock,
  List<Override> overrides = const [],
}) {
  final db = AppDatabase.encrypted(key: testKey);
  final container = ProviderContainer(
    overrides: [
      databaseProvider.overrideWithValue(db),
      clockProvider.overrideWithValue((clock ?? FakeClock()).call),
      hlcNodeProvider.overrideWithValue('test-node'),
      ...overrides,
    ],
  );
  addTearDown(() async {
    container.dispose();
    await db.close();
  });
  return container;
}

/// The current value of a live provider, once pending database work settles.
///
/// Riverpod 3 pauses providers nobody listens to, so this listens while
/// reading, as a screen would.
Future<T> latest<T>(
  ProviderContainer c,
  ProviderListenable<Future<T>> future,
) async {
  final sub = c.listen(future, (_, _) {});
  addTearDown(sub.close);
  await pumpEventQueue();
  return sub.read();
}
