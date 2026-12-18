import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/database.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/data/rate_source.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/rate.dart';
import 'package:qirsh/domain/reminders.dart';
import 'package:qirsh/features/reminders/reminders_providers.dart';
import 'package:qirsh/features/inbox/incoming.dart';
import 'package:qirsh/features/splash/splash_screen.dart';

const testKey =
    '00112233445566778899aabbccddeeff00112233445566778899aabbccddeeff';

/// A fake wall clock tests can move.
class FakeClock {
  DateTime now = DateTime.utc(2026, 12, 12, 9);
  DateTime call() => now;
}

/// A rate source that answers from a table, or is offline. Tests never touch
/// the network.
class FakeRateSource implements RateSource {
  /// `'USD>EGP': '54.2'`.
  final rates = <String, String>{};
  bool offline = false;
  final calls = <String>[];

  @override
  Future<Rate> fetch({
    required String base,
    required String quote,
    CalendarDay? day,
  }) async {
    calls.add('$base>$quote@${day ?? 'latest'}');
    final text = rates['$base>$quote'];
    if (offline || text == null) throw const RateUnavailableException();
    return Rate.tryParse(text)!;
  }
}

/// Nothing is ever shared or linked: tests never touch the plugins.
class SilentIncoming implements IncomingSource {
  @override
  Stream<String> get sharedText => const Stream.empty();
  @override
  Stream<Uri> get links => const Stream.empty();
}

/// The real providers and repositories on an in-memory encrypted database.
/// [overrides] swap in extra fakes, such as a counting repository.
ProviderContainer makeContainer({
  FakeClock? clock,
  FakeRateSource? rates,
  IncomingSource? incoming,
  FakeReminderScheduler? reminders,

  /// Tests skip the cold-start splash unless they are about it.
  bool splash = false,
  List<Override> overrides = const [],
}) {
  final db = AppDatabase.encrypted(key: testKey);
  final container = ProviderContainer(
    overrides: [
      databaseProvider.overrideWithValue(db),
      clockProvider.overrideWithValue((clock ?? FakeClock()).call),
      hlcNodeProvider.overrideWithValue('test-node'),
      rateSourceProvider.overrideWithValue(rates ?? FakeRateSource()),
      incomingSourceProvider.overrideWithValue(incoming ?? SilentIncoming()),
      reminderSchedulerProvider.overrideWithValue(
        reminders ?? FakeReminderScheduler(),
      ),
      if (!splash) splashPendingProvider.overrideWith(SplashOff.new),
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

/// A reminder scheduler that only remembers what it was asked. Tests never
/// touch the plugin.
class FakeReminderScheduler implements ReminderScheduler {
  /// What the phone answers when asked for permission.
  bool allowed = true;
  int permissionAsks = 0;

  /// The Reminders scheduled now: the last [replaceAll].
  List<Reminder> scheduled = [];
  int replaceCalls = 0;

  @override
  Future<bool> requestPermission() async {
    permissionAsks++;
    return allowed;
  }

  @override
  Future<void> replaceAll(List<Reminder> reminders) async {
    replaceCalls++;
    scheduled = reminders;
  }
}

/// A splash that has already been (cold start over).
class SplashOff extends SplashPending {
  @override
  bool build() => false;
}
