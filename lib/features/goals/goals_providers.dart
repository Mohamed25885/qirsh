import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/goals_repository.dart';
import '../../data/providers.dart';
import '../../domain/calendar_day.dart';
import '../../domain/first_weekday.dart';
import '../../domain/money.dart';
import '../../domain/rate.dart';
import '../budgets/budgets_providers.dart';
import '../entries/entries_providers.dart';

final _homeCountryProvider = FutureProvider<String?>(
  (ref) => ref.watch(locationSourceProvider).homeCountry(),
);

/// The day weeks start on in the phone's region (ADR 0026, 0052): that of its
/// SIM card, as "English (United States)" is a common language in Egypt too;
/// without one, that of its language.
final firstWeekdayProvider = Provider<int>(
  (ref) => firstWeekdayOf(
    ref.watch(_homeCountryProvider).value ??
        PlatformDispatcher.instance.locale.countryCode,
  ),
);

/// Every live Goal and what its Goal Account holds, the soonest date first.
final goalsProvider = StreamProvider<List<GoalFacts>>(
  (ref) => ref
      .watch(goalsRepositoryProvider)
      .watchAll(ref.watch(currentMonthDayProvider)),
);

/// The Goals that were used or stopped, the latest first.
final pastGoalsProvider = StreamProvider<List<PastGoal>>(
  (ref) => ref.watch(goalsRepositoryProvider).watchPast(),
);

/// How every Goal stands: the ones behind first and the Reached ones last,
/// each by date.
final goalProgressProvider = Provider<List<GoalProgress>>((ref) {
  final today = ref.watch(currentMonthDayProvider);
  final all = [
    for (final f in ref.watch(goalsProvider).value ?? const <GoalFacts>[])
      goalProgress(
        (key) => ref.watch(dayRateProvider(key)).value?.rate,
        f,
        today,
        firstWeekday: ref.watch(firstWeekdayProvider),
      ),
  ];
  int rank(GoalProgress p) => switch (p.status) {
    GoalStatus.behind => 0,
    GoalStatus.onTrack || null => 1,
    GoalStatus.reached => 2,
  };
  return [
    for (final r in const [0, 1, 2]) ...all.where((p) => rank(p) == r),
  ];
});

/// How [facts] stand [today], with the rates [rateOf] knows: this month's
/// first one for the needed amount, the latest for the rest (ADR 0026).
GoalProgress goalProgress(
  Rate? Function(DayRateKey key) rateOf,
  GoalFacts facts,
  CalendarDay today, {
  int firstWeekday = DateTime.monday,
}) {
  final from = facts.balance.currency, to = facts.goal.target.currency;
  if (facts.goal.every != null) {
    return GoalProgress.every(
      goal: facts.goal,
      balance: facts.balance,
      moves: facts.moves,
      today: today,
      firstWeekday: firstWeekday,
      rateOn: (day) =>
          from == to ? null : rateOf((from: from, to: to, day: day)),
    );
  }
  final rate = from == to ? null : rateOf((from: from, to: to, day: today));
  return GoalProgress(
    goal: facts.goal,
    balance: facts.balance,
    start: facts.start,
    arrived: facts.arrived,
    today: today,
    startRate: from == to
        ? null
        : rateOf((from: from, to: to, day: today.firstOfMonth)) ?? rate,
    rate: rate,
  );
}

/// What the live Goals under each Account hold, by that Account's id. It is
/// all in the Account's own currency.
final goalsUnderProvider = Provider<Map<String, Money>>((ref) {
  final totals = <String, Money>{};
  for (final f in ref.watch(goalsProvider).value ?? const <GoalFacts>[]) {
    if (f.goal.parentId case final id?) {
      totals[id] = Money(
        (totals[id]?.minorUnits ?? 0) + f.balance.minorUnits,
        f.balance.currency,
      );
    }
  }
  return totals;
});
