import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/account.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/features/budgets/budgets_providers.dart';
import 'package:qirsh/domain/goal.dart';
import 'package:qirsh/features/entries/entries_providers.dart';
import 'package:qirsh/features/goals/goals_providers.dart';

import '../../tool/sample_data.dart';
import '../helpers.dart';

void main() {
  // The 1st and 31st too: days are counted from today, across months.
  for (final now in [
    DateTime(2026, 12, 22, 10),
    DateTime(2027, 3, 1, 9),
    DateTime(2027, 5, 31, 23),
  ]) {
    test('the sample data covers every feature on $now', () async {
      final c = makeContainer(clock: FakeClock()..now = now);
      expect(await addSampleData(c), isTrue);
      final today = CalendarDay.of(now);

      final entries = await latest(c, entryItemsProvider.future);
      expect({for (final e in entries) e.type}, EntryType.values.toSet());
      expect(entries.any((e) => e.coverage != null), isTrue);
      expect(entries.any((e) => e.tagIds.isNotEmpty), isTrue);
      expect(entries.any((e) => e.debitCardId != null), isTrue);
      expect(entries.any((e) => e.refundOfEntryId != null), isTrue);
      expect({
        for (final e in entries) e.paidDate.firstOfMonth,
      }, hasLength(greaterThanOrEqualTo(6)));
      expect(entries.every((e) => e.paidDate <= today), isTrue);

      final accounts = await latest(c, allBalancesProvider.future);
      expect(
        {for (final b in accounts) b.account.type},
        {...AccountType.values},
      );
      // Nobody's bank account or wallet is below zero.
      for (final b in accounts) {
        if (b.account.type == AccountType.creditCard) continue;
        expect(
          b.balance.minorUnits,
          greaterThanOrEqualTo(0),
          reason: '${b.account}',
        );
      }

      final trips = await c.read(tripsRepositoryProvider).watchAll().first;
      expect(trips, hasLength(3));
      expect(trips[0].endedOn, isNotNull);
      expect(trips[1].start <= today && today <= trips[1].end!, isTrue);
      expect(trips[2].start > today, isTrue);
      expect(trips[2].end, isNull);

      await latest(c, goalsProvider.future);
      expect(
        [
          for (final g in c.read(goalProgressProvider))
            if (!g.converted) g.status,
        ],
        [GoalStatus.behind, GoalStatus.behind, GoalStatus.onTrack],
      );
      expect(
        (await latest(c, pastGoalsProvider.future)).single.reached,
        isTrue,
      );

      final repo = c.read(entriesRepositoryProvider);
      final pending = await repo.watchPending().first;
      expect(pending.any((e) => e.title == 'Rent'), isTrue);
      expect(pending.any((e) => e.installmentPlanId != null), isTrue);
      expect(await repo.watchDeleted().first, isNotEmpty);
      expect(await latest(c, recurringRulesProvider.future), hasLength(3));
      expect(
        await c.read(installmentsRepositoryProvider).watchPlans().first,
        hasLength(3),
      );
      expect(
        await c.read(mergeRepositoryProvider).watchConflicts().first,
        isNotEmpty,
      );
    });
  }

  Future<ProviderContainer> setUpIn(String currency) async {
    final c = makeContainer();
    await c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: currency);
    return c;
  }

  test('an app that was only set up gets it', () async {
    expect(await addSampleData(await setUpIn('EGP')), isTrue);
  });

  test('it leaves an app that already holds something alone', () async {
    expect(await addSampleData(await setUpIn('USD')), isFalse);

    for (final make in <Future<void> Function(ProviderContainer)>[
      (c) => c.read(tagsRepositoryProvider).add('mine'),
      (c) => c.read(categoriesRepositoryProvider).add('Mine'),
      (c) => c
          .read(budgetsRepositoryProvider)
          .setMonthlyBudget(month: '2026-12', amount: Money(100, 'EGP')),
      (c) => c
          .read(accountsRepositoryProvider)
          .createBankAccount(name: 'Mine', currency: 'EGP'),
    ]) {
      final c = await setUpIn('EGP');
      await make(c);
      expect(await addSampleData(c), isFalse);
      expect(await latest(c, entryItemsProvider.future), isEmpty);
    }
  });
}
