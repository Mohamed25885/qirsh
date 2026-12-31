import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint, listEquals, setEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/device_preferences.dart';
import '../../core/digits.dart';
import '../../core/local_notifications.dart';
import '../../core/number_marks.dart';
import '../../core/quick_lines.dart';
import '../../data/accounts_repository.dart';
import '../../data/providers.dart';
import '../../domain/account.dart';
import '../../domain/local_time.dart';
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

/// What was in the Inbox when something new last came, and when that was. Kept
/// on the phone, so that an old Inbox stays silent after its two Reminders
/// (ADR 0067).
typedef InboxNews = ({DateTime? since, Set<String> ids});

final inboxNewsProvider =
    AsyncNotifierProvider<PhonePreference<InboxNews>, InboxNews>(
      () => PhonePreference(
        'inboxNews',
        (since: null, ids: const {}),
        decode: (saved) {
          final map = jsonDecode(saved as String) as Map<String, Object?>;
          final since = map['since'] as int?;
          return (
            since: since == null
                ? null
                : DateTime.fromMillisecondsSinceEpoch(since),
            ids: {...(map['ids']! as List).cast()},
          );
        },
        encode: (news) => jsonEncode({
          'since': news.since?.millisecondsSinceEpoch,
          'ids': [...news.ids],
        }),
      ),
    );

/// When something last came to an Inbox that now holds [ids].
DateTime _newestOf(InboxNews news, Set<String> ids, DateTime now) =>
    news.ids.containsAll(ids) ? news.since ?? now : now;

/// The ids noted before they are in the Inbox, by [noteArrival].
final _arrivingProvider = Provider((_) => <String>{});

/// Notes that [id], which joins the Inbox next, came [at] an earlier time: the
/// phone may have reminded about it already (ADR 0067).
Future<void> noteArrival(Ref ref, String id, DateTime at) async {
  final news = await ref.read(inboxNewsProvider.future);
  if (news.ids.contains(id)) return;
  ref.read(_arrivingProvider).add(id);
  final since = news.since;
  await ref.read(inboxNewsProvider.notifier).set((
    since: since == null || since.isBefore(at) ? at : since,
    ids: {...news.ids, id},
  ));
}

/// The times of the Inbox Reminders that are on, none while Reminders are off,
/// or null until they have loaded.
final inboxTimesProvider = Provider<List<InboxTime>?>((ref) {
  final enabled = ref.watch(remindersEnabledProvider);
  final times = [
    ref.watch(inboxEveningProvider),
    ref.watch(inboxMorningProvider),
  ];
  if (!enabled.hasValue || times.any((t) => !t.hasValue)) return null;
  return [
    if (enabled.requireValue)
      // The same time twice is one Reminder.
      ...{
        for (final t in times)
          if (t.requireValue case (:final hour, :final minute, on: true))
            (hour: hour, minute: minute),
      },
  ];
});

/// Every Reminder that should be scheduled now, or null until what it is
/// planned from has loaded.
final reminderPlanProvider = Provider<List<Reminder>?>((ref) {
  final rules = ref.watch(recurringRulesProvider);
  final balances = ref.watch(balancesProvider);
  final inbox = ref.watch(inboxIdsProvider);
  final news = ref.watch(inboxNewsProvider);
  final inboxTimes = ref.watch(inboxTimesProvider);
  final goals = ref.watch(goalsProvider);
  final enabled = ref.watch(remindersEnabledProvider);
  if (!rules.hasValue ||
      !balances.hasValue ||
      inbox == null ||
      !news.hasValue ||
      inboxTimes == null ||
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
  final now = ref.watch(clockProvider)();
  return planReminders(
    now: now,
    rules: rules.requireValue,
    cards: [for (final c in ref.watch(owingCardsProvider)) c.due],
    inbox: inbox.isEmpty
        ? null
        : (since: _newestOf(news.requireValue, inbox, now), times: inboxTimes),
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
  void noteInbox() {
    final inbox = ref.read(inboxIdsProvider);
    final news = ref.read(inboxNewsProvider).value;
    if (inbox == null || news == null) return;
    // One still on its way is kept, or it would count as new when it lands.
    final arriving = ref.read(_arrivingProvider)..removeAll(inbox);
    final ids = {...inbox, ...arriving.intersection(news.ids)};
    if (setEquals(ids, news.ids)) return;
    final now = ref.read(clockProvider)();
    ref.read(inboxNewsProvider.notifier).set((
      since: _newestOf(news, ids, now),
      ids: ids,
    ));
  }

  ref.listen(inboxIdsProvider, (_, _) => noteInbox());
  // Only once it has loaded, not on what is noted here.
  ref.listen(inboxNewsProvider, (before, _) {
    if (before?.hasValue != true) noteInbox();
  }, fireImmediately: true);
  List<Reminder>? last;
  List<InboxTime>? lastTimes;
  // One after another, so a replace never starts while the last still runs.
  var queue = Future<void>.value();
  void send() {
    final plan = ref.read(reminderPlanProvider);
    final times = ref.read(inboxTimesProvider);
    if (plan == null || times == null) return;
    // An unchanged plan isn't sent again.
    if (last != null &&
        listEquals(last, plan) &&
        listEquals(lastTimes, times)) {
      return;
    }
    last = plan;
    lastTimes = times;
    queue = queue.then((_) async {
      try {
        await ref.read(reminderSchedulerProvider).replaceAll(plan);
        // After it, so that a failure leaves the ones the phone made itself.
        await ref
            .read(quickLinesProvider)
            .remindAt(
              [
                for (final (:hour, :minute) in times)
                  clockText(hour, minute),
              ],
              [
                for (final r in plan)
                  if (r.kind == ReminderKind.inbox) r.at,
              ],
            );
      } on Object catch (error) {
        // Tried again when the plan next changes or the app next starts.
        last = null;
        debugPrint('Scheduling Reminders failed: $error');
      }
    });
  }

  ref.listen(reminderPlanProvider, (_, _) => send());
  ref.listen(inboxTimesProvider, (_, _) => send());
  send();
});
