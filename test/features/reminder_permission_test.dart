import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/features/entries/entries_providers.dart';
import 'package:qirsh/features/reminders/reminder_permission.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

Future<(ProviderContainer, FakeReminderScheduler)> start(
  WidgetTester tester, {
  bool allowed = true,
  Future<void> Function(ProviderContainer c)? seed,
}) async {
  final scheduler = FakeReminderScheduler()..allowed = allowed;
  final c = makeContainer(reminders: scheduler);
  await tester.runAsync(() async {
    await c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP');
    await seed?.call(c);
  });
  await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
  return (c, scheduler);
}

Future<void> pending(ProviderContainer c) async {
  final food = (await latest(c, categoriesProvider.future)).first.id;
  await c
      .read(entriesRepositoryProvider)
      .logPendingExpense(
        title: 'Test',
        accountId: AccountsRepository.cashWalletId('EGP'),
        amount: Money(100, 'EGP'),
        categoryId: food,
        paidDate: CalendarDay(2026, 12, 12),
      );
}

/// Lets database reads (real I/O) finish.
Future<void> drain(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }
  await settle(tester);
}

Future<void> openInbox(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('openInbox')));
  await drain(tester);
}

void main() {
  group('ReminderPermission', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('asks once, and a no is remembered', () async {
      final scheduler = FakeReminderScheduler()..allowed = false;
      final c = makeContainer(reminders: scheduler);
      final permission = c.read(reminderPermissionProvider);
      expect(await permission.askOnce(), isTrue);
      expect(await permission.askOnce(), isFalse);
      expect(scheduler.permissionAsks, 1);
    });

    test('a yes is asked once as well', () async {
      final scheduler = FakeReminderScheduler();
      final c = makeContainer(reminders: scheduler);
      final permission = c.read(reminderPermissionProvider);
      expect(await permission.askOnce(), isFalse);
      await permission.askOnce();
      expect(scheduler.permissionAsks, 1);
    });
  });

  testWidgets('saving a Credit Card asks, and says so when refused', (
    tester,
  ) async {
    final (_, scheduler) = await start(tester, allowed: false);
    await tester.tap(find.byTooltip('Accounts'));
    await settle(tester);
    await tester.scrollUntilVisible(
      find.text('Add Account'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    Scrollable.ensureVisible(
      tester.element(find.text('Add Account')),
      alignment: 0.5,
    );
    await settle(tester);
    await tester.tap(find.text('Add Account'));
    await settle(tester);
    await tester.ensureVisible(find.text('Credit Card'));
    await tester.tap(find.text('Credit Card'));
    await settle(tester);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Platinum');
    await tester.enterText(fields.at(2), '50000');
    await tester.enterText(fields.at(3), '25');
    await tester.enterText(fields.at(4), '12');
    await tester.tap(find.text('Add Credit Card'));
    await drain(tester);
    expect(find.text('Platinum'), findsOneWidget);
    expect(find.textContaining('Reminders are off'), findsOneWidget);
    expect(scheduler.permissionAsks, 1);
  });

  testWidgets('opening an empty Inbox does not ask', (tester) async {
    final (_, scheduler) = await start(tester);
    await openInbox(tester);
    expect(scheduler.permissionAsks, 0);
  });

  testWidgets('opening the Inbox with Pending Entries asks once', (
    tester,
  ) async {
    final (_, scheduler) = await start(tester, seed: pending);
    await openInbox(tester);
    expect(scheduler.permissionAsks, 1);
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await drain(tester);
    await openInbox(tester);
    expect(scheduler.permissionAsks, 1);
  });

  testWidgets('a denial in the Inbox is remembered and not nagged about', (
    tester,
  ) async {
    final (_, scheduler) = await start(tester, allowed: false, seed: pending);
    await openInbox(tester);
    expect(find.textContaining('Reminders are off'), findsOneWidget);
    expect(scheduler.permissionAsks, 1);
  });
}
