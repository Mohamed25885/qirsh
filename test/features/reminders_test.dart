import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry.dart';
import 'package:qirsh/domain/goal.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/recurrence.dart';
import 'package:qirsh/domain/recurring_rule.dart';
import 'package:qirsh/domain/reminders.dart';
import 'package:qirsh/features/entries/entries_providers.dart';
import 'package:qirsh/features/goals/goals_providers.dart';
import 'package:qirsh/features/reminders/reminder_permission.dart';
import 'package:qirsh/features/reminders/reminders_providers.dart';

import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';

Money egp(int minor) => Money(minor, 'EGP');

void main() {
  late ProviderContainer c;
  late FakeReminderScheduler scheduler;
  late FakeClock clock;
  late String wallet, food, card;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    scheduler = FakeReminderScheduler();
    clock = FakeClock()..now = DateTime(2026, 12, 12, 8);
    c = makeContainer(clock: clock, reminders: scheduler);
    await c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP');
    final accounts = c.read(accountsRepositoryProvider);
    wallet = AccountsRepository.cashWalletId('EGP');
    await accounts.ensureCashWallet('EGP');
    card = await accounts.createCreditCard(
      name: 'Visa',
      terms: CreditCardTerms(limit: egp(1000000), statementDay: 5, dueDay: 20),
    );
    food = (await latest(c, categoriesProvider.future)).first.id;
  });

  /// Listens as the app shell does, lets the database settle, and returns
  /// what is scheduled.
  Future<List<Reminder>> synced() async {
    final sub = c.listen(reminderSyncProvider, (_, _) {});
    addTearDown(sub.close);
    await pumpEventQueue(times: 50);
    return scheduler.scheduled;
  }

  Iterable<Reminder> ofKind(List<Reminder> all, ReminderKind k) =>
      all.where((r) => r.kind == k);

  test('a card with nothing owed has no Due Day reminder', () async {
    expect(ofKind(await synced(), ReminderKind.cardDue), isEmpty);
  });

  test('a Due Day reminder is scheduled while the card owes, and goes when it is paid', () async {
    final entries = c.read(entriesRepositoryProvider);
    await entries.logExpense(
      title: 'Test',
      accountId: card,
      amount: egp(320000),
      categoryId: food,
      paidDate: CalendarDay(2026, 12, 3),
    );
    final owed = ofKind(await synced(), ReminderKind.cardDue).toList();
    expect(owed.map((r) => r.subject), everyElement('Visa'));
    expect(owed.map((r) => r.day), everyElement(CalendarDay(2026, 12, 20)));
    expect(owed, hasLength(2));

    // A partial Card Payment: still owed, still reminded.
    await entries.logCardPayment(
      title: 'Test',
      cardId: card,
      fromAccountId: null,
      amount: egp(100000),
      paidDate: CalendarDay(2026, 12, 12),
    );
    await pumpEventQueue(times: 50);
    expect(ofKind(scheduler.scheduled, ReminderKind.cardDue), hasLength(2));

    // "I paid": the rest goes in, and the reminder is cancelled.
    await entries.logCardPayment(
      title: 'Test',
      cardId: card,
      fromAccountId: wallet,
      amount: egp(220000),
      paidDate: CalendarDay(2026, 12, 12),
    );
    await pumpEventQueue(times: 50);
    expect(ofKind(scheduler.scheduled, ReminderKind.cardDue), isEmpty);
  });

  test('a rule gets reminders, and deleting it cancels them', () async {
    final id = await c
        .read(recurringRepositoryProvider)
        .add(
          RecurringRule.draft(
            kind: EntryType.expense,
            name: 'Rent',
            accountId: wallet,
            amount: egp(5000),
            categoryId: food,
            recurrence: const Recurrence(RecurrenceUnit.months),
            start: CalendarDay(2026, 12, 25),
            remindDaysBefore: 2,
          ),
        );
    expect(
      ofKind(await synced(), ReminderKind.rule).first.at,
      DateTime(2026, 12, 23, 9),
    );
    await c.read(recurringRepositoryProvider).delete(id);
    await pumpEventQueue(times: 50);
    expect(ofKind(scheduler.scheduled, ReminderKind.rule), isEmpty);
  });

  test('Pending Entries get a reminder until the Inbox is empty', () async {
    final entries = c.read(entriesRepositoryProvider);
    final id = await entries.logPendingExpense(
      title: 'Test',
      accountId: wallet,
      amount: egp(100),
      categoryId: food,
      paidDate: CalendarDay(2026, 12, 12),
    );
    expect(ofKind(await synced(), ReminderKind.pending), hasLength(1));
    await entries.discard(id);
    await pumpEventQueue(times: 50);
    expect(ofKind(scheduler.scheduled, ReminderKind.pending), isEmpty);
  });

  for (final end in ['switched off', 'used', 'stopped', 'deleted']) {
    test('a Goal that is $end loses its notifications', () async {
      final goals = c.read(goalsRepositoryProvider);
      final entries = c.read(entriesRepositoryProvider);
      final id = await goals.create(
        name: 'Rainy day',
        target: egp(50000),
        date: end == 'stopped' ? null : CalendarDay(2027, 3, 22),
        every: end == 'stopped' ? GoalEvery.week : null,
        started: end == 'stopped' ? CalendarDay(2026, 12, 12) : null,
        keptIn: 'EGP',
      );
      final account = (await latest(
        c,
        goalsProvider.future,
      )).single.goal.accountId;
      Future<void> move(int amount) => entries.logTransfer(
        title: 'Transfer',
        fromAccountId: amount > 0 ? wallet : account,
        toAccountId: amount > 0 ? account : wallet,
        amount: egp(amount.abs()),
        paidDate: CalendarDay(2026, 12, 12),
      );
      await move(30000);
      expect(ofKind(await synced(), ReminderKind.goal), hasLength(3));
      if (end != 'switched off') await move(-30000);
      await switch (end) {
        'switched off' => goals.setNotes(id, false),
        'deleted' => goals.delete(id),
        _ => goals.close(account, CalendarDay(2026, 12, 12)),
      };
      await pumpEventQueue(times: 50);
      expect(ofKind(scheduler.scheduled, ReminderKind.goal), isEmpty);
    });
  }

  test('what was planned before notifications were allowed is sent once they '
      'are', () async {
    await synced();
    final calls = scheduler.replaceCalls;
    expect(await c.read(reminderPermissionProvider).askOnce(), isFalse);
    await pumpEventQueue(times: 50);
    expect(scheduler.replaceCalls, calls + 1);
  });

  test('an unchanged plan is not scheduled again', () async {
    await synced();
    final calls = scheduler.replaceCalls;
    c.invalidate(recurringRulesProvider);
    await pumpEventQueue(times: 50);
    expect(scheduler.replaceCalls, calls);
  });
}
