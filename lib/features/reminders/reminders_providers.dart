import 'package:flutter/foundation.dart' show debugPrint, listEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/device_preferences.dart';
import '../../core/digits.dart';
import '../../core/local_notifications.dart';
import '../../core/number_marks.dart';
import '../../data/accounts_repository.dart';
import '../../data/providers.dart';
import '../../domain/account.dart';
import '../../domain/money.dart';
import '../../domain/number_marks.dart';
import '../../domain/reminders.dart';
import '../budgets/budgets_providers.dart';
import '../entries/entries_providers.dart';
import '../goals/goals_providers.dart';
import '../inbox/inbox_providers.dart';

/// How Reminders reach the phone. Tests override it with a fake one
/// (ADR 0024).
final reminderSchedulerProvider = Provider<ReminderScheduler>(
  (ref) => LocalNotificationScheduler(
    arabicIndic: () => ref.read(arabicIndicDigitsProvider).value ?? false,
    marks: () => ref.read(numberMarksProvider).value ?? NumberMarks.standard,
  ),
);

/// The Credit Cards that owe something and have a Due Day, with their
/// balances: what Due Day Reminders and Home's Upcoming are about
/// (ADR 0024).
final owingCardsProvider =
    Provider<List<({AccountBalance balance, CardDue due})>>(
      (ref) => [
        for (final b in ref.watch(balancesProvider).value ?? <AccountBalance>[])
          // A Credit Card's balance is negative when it owes (ADR 0015).
          if (b.account.type == AccountType.creditCard &&
              b.account.dueDay != null &&
              b.balance.minorUnits < 0)
            (
              balance: b,
              due: CardDue(
                id: b.account.id,
                name: b.account.name ?? '',
                dueDay: b.account.dueDay!,
                owed: Money(-b.balance.minorUnits, b.balance.currency),
              ),
            ),
      ],
    );

/// Every Reminder that should be scheduled now, or null until what it is
/// planned from has loaded.
final reminderPlanProvider = Provider<List<Reminder>?>((ref) {
  final rules = ref.watch(recurringRulesProvider);
  final balances = ref.watch(balancesProvider);
  final pending = ref.watch(pendingCountProvider);
  final goals = ref.watch(goalsProvider);
  final enabled = ref.watch(remindersEnabledProvider);
  if (!rules.hasValue ||
      !balances.hasValue ||
      !pending.hasValue ||
      !goals.hasValue ||
      !enabled.hasValue) {
    return null;
  }
  // Without its rate a Goal has nothing to say, and planning now would cancel
  // what it has.
  final month = ref.watch(currentMonthDayProvider);
  for (final f in goals.requireValue) {
    final from = f.balance.currency, to = f.goal.target.currency;
    if (from == to || f.goal.date == null || !f.goal.notes) continue;
    for (final day in {month, month.firstOfMonth}) {
      final rate = ref.watch(dayRateProvider((from: from, to: to, day: day)));
      if (rate.isLoading && !rate.hasValue) return null;
    }
  }
  // Off clears what is scheduled: an empty plan replaces it.
  if (!enabled.requireValue) return const [];
  return planReminders(
    now: ref.watch(clockProvider)(),
    rules: rules.requireValue,
    cards: [for (final c in ref.watch(owingCardsProvider)) c.due],
    pendingCount: pending.requireValue,
    goals: ref.watch(goalProgressProvider),
  );
});

/// Keeps the phone's scheduled Reminders equal to the plan: whenever a rule,
/// a balance, a Goal or the Inbox changes, the old ones are replaced. A Card
/// Payment that settles a card, or a deleted rule, so cancels its Reminders
/// without anything calling cancel (ADR 0024). Watch it from the app shell.
final reminderSyncProvider = Provider<void>((ref) {
  // The amounts in them are written in these.
  ref.watch(arabicIndicDigitsProvider);
  ref.watch(numberMarksProvider);
  List<Reminder>? last;
  // One after another, so a replace never starts while the last still runs.
  var queue = Future<void>.value();
  ref.listen(reminderPlanProvider, (_, plan) {
    // An unchanged plan isn't sent again.
    if (plan == null || (last != null && listEquals(last, plan))) return;
    last = plan;
    queue = queue.then((_) async {
      try {
        await ref.read(reminderSchedulerProvider).replaceAll(plan);
      } on Object catch (error) {
        // Tried again when the plan next changes or the app next starts.
        last = null;
        debugPrint('Scheduling Reminders failed: $error');
      }
    });
  }, fireImmediately: true);
});
