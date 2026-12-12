import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/hlc.dart';
import 'accounts_repository.dart';
import 'categories_repository.dart';
import 'database.dart';
import 'entries_repository.dart';
import 'settings_repository.dart';

// The database and the HLC node need async setup (reading the Keystore or
// Keychain), so main() does that first and overrides these two in its
// ProviderScope. Tests override them with an in-memory database.
final databaseProvider = Provider<AppDatabase>(
  (ref) => throw UnimplementedError('Overridden in main()'),
);
final hlcNodeProvider = Provider<String>(
  (ref) => throw UnimplementedError('Overridden in main()'),
);

/// The wall clock. Tests override it with a fake one.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final hlcClockProvider = Provider(
  (ref) => HlcClock(
    node: ref.watch(hlcNodeProvider),
    now: ref.watch(clockProvider),
  ),
);

final accountsRepositoryProvider = Provider(
  (ref) => AccountsRepository(
    ref.watch(databaseProvider),
    ref.watch(hlcClockProvider),
  ),
);

final settingsRepositoryProvider = Provider(
  (ref) => SettingsRepository(
    ref.watch(databaseProvider),
    ref.watch(hlcClockProvider),
    ref.watch(accountsRepositoryProvider),
  ),
);

final categoriesRepositoryProvider = Provider(
  (ref) => CategoriesRepository(ref.watch(databaseProvider)),
);

final entriesRepositoryProvider = Provider(
  (ref) => EntriesRepository(
    ref.watch(databaseProvider),
    ref.watch(hlcClockProvider),
  ),
);
