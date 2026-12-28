import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../core/location_source.dart';
import '../domain/calendar_day.dart';
import '../domain/hlc.dart';
import '../domain/rate.dart';
import '../domain/recurring_rule.dart';
import 'accounts_repository.dart';
import 'categories_repository.dart';
import 'category_rules_repository.dart';
import 'database.dart';
import 'entries_repository.dart';
import 'goals_repository.dart';
import 'installments_repository.dart';
import 'people_repository.dart';
import 'merge_repository.dart';
import 'rate_source.dart';
import 'reading_jobs_repository.dart';
import 'rates_repository.dart';
import 'recurring_repository.dart';
import 'review_items_repository.dart';
import 'saved_answers_repository.dart';
import 'settings_repository.dart';
import 'tags_repository.dart';
import 'trips_repository.dart';

// The pattern every feature follows (ADR 0006):
// - Reading: a feature's StreamProvider watches a repository's live query, and
//   widgets `ref.watch` that provider, so screens update on their own.
// - Writing: widgets call `ref.read(someRepositoryProvider).method(...)`. The
//   live queries then emit the new data; nothing is refreshed by hand.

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

/// Where the phone is. Tests override it with a fake one.
final locationSourceProvider = Provider<LocationSource>(
  (ref) => const PhoneLocationSource(),
);

final hlcClockProvider = Provider(
  (ref) =>
      HlcClock(node: ref.watch(hlcNodeProvider), now: ref.watch(clockProvider)),
);

/// Where rates come from: fawazahmed0/exchange-api, then Frankfurter
/// (ADR 0002). Tests override it with a fake and never touch the network.
final rateSourceProvider = Provider<RateSource>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return FallbackRateSource([
    FawazahmedRateSource(client),
    FrankfurterRateSource(client),
  ]);
});

final ratesRepositoryProvider = Provider(
  (ref) => RatesRepository(
    ref.watch(databaseProvider),
    ref.watch(rateSourceProvider),
    ref.watch(clockProvider),
  ),
);

/// The cached rates into [to] by currency, for the CurrencySheet. Cache only:
/// it never fetches.
final cachedRatesToProvider = FutureProvider.autoDispose
    .family<Map<String, ({Rate rate, CalendarDay day})>, String>(
      (ref, to) => ref.watch(ratesRepositoryProvider).cachedLatestTo(to),
    );

/// Keeps every currency's rate for the CurrencySheet: fetched once a day while
/// the app's shell listens, and again when the Default Currency changes (#180).
final dailyRatesProvider = FutureProvider.autoDispose<void>((ref) async {
  final currency = ref.watch(
    settingsProvider.select((s) => s.value?.defaultCurrency),
  );
  if (currency == null) return;
  await ref.watch(ratesRepositoryProvider).refreshAll(currency);
  if (ref.mounted) ref.invalidate(cachedRatesToProvider);
});

final accountsRepositoryProvider = Provider(
  (ref) => AccountsRepository(
    ref.watch(databaseProvider),
    ref.watch(hlcClockProvider),
  ),
);

/// The Merge, for a Merge Import now and for sync later (ADR 0044).
final mergeRepositoryProvider = Provider(
  (ref) => MergeRepository(
    ref.watch(databaseProvider),
    ref.watch(hlcClockProvider),
    ref.watch(installmentsRepositoryProvider),
    ref.watch(recurringRepositoryProvider),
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
  (ref) => CategoriesRepository(
    ref.watch(databaseProvider),
    ref.watch(hlcClockProvider),
  ),
);

final peopleRepositoryProvider = Provider(
  (ref) => PeopleRepository(
    ref.watch(databaseProvider),
    ref.watch(hlcClockProvider),
  ),
);

final billDraftRepositoryProvider = Provider(
  (ref) => BillDraftRepository(ref.watch(databaseProvider)),
);

final reviewItemsRepositoryProvider = Provider(
  (ref) => ReviewItemsRepository(ref.watch(databaseProvider)),
);

final readingJobsRepositoryProvider = Provider(
  (ref) => ReadingJobsRepository(ref.watch(databaseProvider)),
);

final categoryRulesRepositoryProvider = Provider(
  (ref) => CategoryRulesRepository(
    ref.watch(databaseProvider),
    ref.watch(hlcClockProvider),
  ),
);

final savedAnswersRepositoryProvider = Provider(
  (ref) => SavedAnswersRepository(
    ref.watch(databaseProvider),
    ref.watch(hlcClockProvider),
  ),
);

final tagsRepositoryProvider = Provider(
  (ref) =>
      TagsRepository(ref.watch(databaseProvider), ref.watch(hlcClockProvider)),
);

final entriesRepositoryProvider = Provider(
  (ref) => EntriesRepository(
    ref.watch(databaseProvider),
    ref.watch(hlcClockProvider),
    ref.watch(ratesRepositoryProvider),
    ref.watch(locationSourceProvider),
  ),
);

final installmentsRepositoryProvider = Provider(
  (ref) => InstallmentsRepository(
    ref.watch(databaseProvider),
    ref.watch(hlcClockProvider),
    ref.watch(entriesRepositoryProvider),
  ),
);

/// The user's Money settings, live. Null until onboarding is finished.
/// Shared by the app shell and Home, so it lives here (ADR 0006).
final settingsProvider = StreamProvider<AppSetting?>(
  (ref) => ref.watch(settingsRepositoryProvider).watch(),
);

/// Every Account but the Goal Accounts with its balance, live. Shared by Home,
/// the Accounts tab and the Expense form, so it lives here (ADR 0006). Goal
/// Accounts are never offered for spending (ADR 0026), so only what moves or
/// names money asks for [allBalancesProvider].
final balancesProvider = StreamProvider<List<AccountBalance>>(
  (ref) => ref.watch(accountsRepositoryProvider).watchBalances(),
);

/// The same with the Goal Accounts.
final allBalancesProvider = StreamProvider<List<AccountBalance>>(
  (ref) => ref.watch(accountsRepositoryProvider).watchBalances(goals: true),
);

final goalsRepositoryProvider = Provider(
  (ref) =>
      GoalsRepository(ref.watch(databaseProvider), ref.watch(hlcClockProvider)),
);

final recurringRepositoryProvider = Provider(
  (ref) => RecurringRepository(
    ref.watch(databaseProvider),
    ref.watch(hlcClockProvider),
    ref.watch(entriesRepositoryProvider),
  ),
);

/// Every live Recurring Rule, updating live (ADR 0023).
final recurringRulesProvider = StreamProvider<List<RecurringRule>>(
  (ref) => ref.watch(recurringRepositoryProvider).watch(),
);

/// Makes the Pending Entries of everything that came round by today:
/// Recurring Rules (ADR 0023), Installments (ADR 0038), and posted fees and
/// commissions (ADR 0041). Run at start, each time the app returns to the
/// foreground, so a phone left on across midnight makes today's, and after a
/// restore. Safe to repeat, and one failing stops neither the others nor the
/// caller.
final catchUpProvider = Provider<Future<void> Function()>(
  (ref) => () async {
    final today = CalendarDay.of(ref.read(clockProvider)());
    final plans = ref.read(installmentsRepositoryProvider);
    Future<void> run(
      String what,
      Future<int> Function(CalendarDay) make,
    ) async {
      try {
        await make(today);
      } on Object catch (e) {
        debugPrint('$what failed: $e');
      }
    }

    await Future.wait([
      run('Recurring Rules', ref.read(recurringRepositoryProvider).generateDue),
      run('Installments', plans.generateDue),
      run('Fees', plans.generateFeeDue),
    ]);
  },
);

final tripsRepositoryProvider = Provider(
  (ref) => TripsRepository(
    ref.watch(databaseProvider),
    ref.watch(hlcClockProvider),
    ref.watch(entriesRepositoryProvider),
    ref.watch(ratesRepositoryProvider),
  ),
);
