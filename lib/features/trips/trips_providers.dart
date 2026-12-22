import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../domain/calendar_day.dart';
import '../../domain/entry_item.dart';
import '../../domain/money.dart';
import '../../domain/trip.dart';
import '../budgets/budgets_providers.dart';
import '../entries/entries_providers.dart';

/// Every live Trip, live, the earliest first.
final tripsProvider = StreamProvider<List<Trip>>(
  (ref) => ref.watch(tripsRepositoryProvider).watchAll(),
);

/// The Trip whose days include [day], if any.
Trip? tripOn(List<Trip> trips, CalendarDay day) =>
    trips.where((t) => t.covers(day)).firstOrNull;

/// Today's Trip, if any.
final activeTripProvider = Provider<Trip?>(
  (ref) => tripOn(
    ref.watch(tripsProvider).value ?? [],
    ref.watch(currentMonthDayProvider),
  ),
);

/// The next Trip to start, if any.
final nextTripProvider = Provider<Trip?>((ref) {
  final today = ref.watch(currentMonthDayProvider);
  return (ref.watch(tripsProvider).value ?? [])
      .where((t) => t.start > today)
      .firstOrNull;
});

/// What a Trip cost in one currency; null once the Trip is gone.
final tripTotalsProvider = StreamProvider.autoDispose
    .family<TripTotals?, ({String tripId, String currency})>((ref, key) {
      final trip = ref
          .watch(tripsProvider)
          .value
          ?.where((t) => t.id == key.tripId)
          .firstOrNull;
      return trip == null
          ? Stream.value(null)
          : ref.watch(tripsRepositoryProvider).watchTotals(trip, key.currency);
    });

/// The Expenses the Trip form offers as Pre-trip Expenses.
final preTripChoicesProvider = StreamProvider.autoDispose
    .family<List<EntryItem>, ({CalendarDay start, String? tripId})>(
      (ref, key) => ref
          .watch(tripsRepositoryProvider)
          .watchPreTripChoices(key.start, tripId: key.tripId),
    );

/// One Entry's amount in another currency, on the day it was paid.
final entryValueProvider = FutureProvider.autoDispose
    .family<Money?, ({String entryId, String currency})>((ref, key) async {
      final entry = ref
          .watch(entryItemsProvider)
          .value
          ?.where((e) => e.id == key.entryId)
          .firstOrNull;
      if (entry == null) return null;
      final value = await ref
          .watch(tripsRepositoryProvider)
          .valueOf(entry, key.currency);
      return value?.money;
    });
