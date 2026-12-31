import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/widgets/account_sheet.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/recurrence.dart';
import 'package:qirsh/domain/recurring_rule.dart';
import 'package:qirsh/domain/reminders.dart';
import 'package:qirsh/features/entries/entries_providers.dart';
import 'package:qirsh/features/inbox/inbox_providers.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

Money egp(int minor) => Money(minor, 'EGP');

final today = CalendarDay(2026, 12, 12);

Future<(ProviderContainer, FakeReminderScheduler)> start(
  WidgetTester tester, {
  bool arabic = false,
  double textScale = 1,
  bool notificationsAllowed = true,
  FakeClock? clock,
  Future<void> Function(ProviderContainer c)? seed,
}) async {
  final scheduler = FakeReminderScheduler()..allowed = notificationsAllowed;
  clock ??= FakeClock()..now = DateTime(2026, 12, 12, 8);
  final c = makeContainer(clock: clock, reminders: scheduler);
  await tester.runAsync(() async {
    await c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP');
    await seed?.call(c);
  });
  await pumpQirsh(
    tester,
    c,
    textScale: textScale,
    phoneStorage: {'locale': arabic ? 'ar' : 'en'},
  );
  await drain(tester);
  return (c, scheduler);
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

Future<void> tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.tap(f);
  await drain(tester);
}

Future<String> seedCard(ProviderContainer c, {int owed = 320000}) async {
  final card = await c
      .read(accountsRepositoryProvider)
      .createCreditCard(
        name: 'Visa',
        terms: CreditCardTerms(
          limit: egp(5000000),
          statementDay: 5,
          dueDay: 20,
        ),
      );
  final food = (await latest(c, categoriesProvider.future)).first.id;
  await c
      .read(entriesRepositoryProvider)
      .logExpense(
        title: 'Test',
        accountId: card,
        amount: egp(owed),
        categoryId: food,
        paidDate: CalendarDay(2026, 12, 3),
      );
  return card;
}

Future<String> seedRule(
  ProviderContainer c, {
  bool estimated = false,
  String name = 'Rent',
}) async {
  final bills = (await latest(
    c,
    categoriesProvider.future,
  )).firstWhere((x) => x.builtIn == 'bills_utilities').id;
  return c
      .read(recurringRepositoryProvider)
      .add(
        RecurringRule.draft(
          kind: EntryType.expense,
          name: name,
          accountId: AccountsRepository.cashWalletId('EGP'),
          amount: egp(40000),
          categoryId: bills,
          recurrence: const Recurrence(RecurrenceUnit.months),
          start: CalendarDay(2026, 12, 25),
          estimated: estimated,
        ),
      );
}

void main() {
  testWidgets(
    'Home lists what is coming, and "I paid" clears the card reminder',
    (tester) async {
      final (c, scheduler) = await start(
        tester,
        seed: (c) async {
          await c.read(accountsRepositoryProvider).ensureCashWallet('EGP');
          await seedCard(c);
          await seedRule(c);
        },
      );
      expect(find.text('UPCOMING'), findsOneWidget);
      expect(find.textContaining('Rent'), findsOneWidget);
      expect(find.textContaining('payment due'), findsOneWidget);
      expect(
        scheduler.scheduled.where((r) => r.kind == ReminderKind.cardDue),
        isNotEmpty,
      );

      await tap(tester, find.byKey(const Key('payCard')));
      // The Card Payment form opens with the whole amount owed filled in.
      expect(
        tester
            .widget<EditableText>(
              find.descendant(
                of: find.byKey(const Key('amount')),
                matching: find.byType(EditableText),
              ),
            )
            .controller
            .text,
        '3,200.00',
      );
      await tap(tester, find.text('Save'));

      expect(find.textContaining('payment due'), findsNothing);
      expect(
        scheduler.scheduled.where((r) => r.kind == ReminderKind.cardDue),
        isEmpty,
      );
      final balances = await tester.runAsync(
        () => c.read(accountsRepositoryProvider).watchBalances().first,
      );
      expect(
        balances!.firstWhere((b) => b.account.name == 'Visa').balance,
        egp(0),
      );
    },
  );

  testWidgets(
    'adding a salary rule makes a Pending Income and asks permission once',
    (tester) async {
      final (c, scheduler) = await start(tester);
      await tap(tester, find.byKey(const Key('openRecurring')));
      expect(find.byKey(const Key('addRule')), findsOneWidget);
      await tap(tester, find.byKey(const Key('addRule')));
      await tap(tester, find.byKey(const Key('kind.income')));
      await tester.enterText(find.byKey(const Key('ruleName')), 'Salary');
      await tester.enterText(find.byKey(const Key('amount')), '25000');
      await tap(tester, find.byKey(const Key('saveRule')));

      final rules = await tester.runAsync(
        () => latest(c, recurringRulesProvider.future),
      );
      expect(rules!.single.kind, EntryType.income);
      expect(rules.single.name, 'Salary');
      expect(rules.single.amount, egp(2500000));
      expect(rules.single.start, today);
      // It starts today, so today's Pending Income is already in the Inbox.
      final pending = await tester.runAsync(
        () => c.read(entriesRepositoryProvider).watchPending().first,
      );
      expect(pending!.single.type, EntryType.income);
      expect(scheduler.permissionAsks, 1);
      expect(find.textContaining('Salary'), findsOneWidget);
    },
  );

  testWidgets('saying no to notifications still saves the rule, and says so', (
    tester,
  ) async {
    final (c, scheduler) = await start(tester, notificationsAllowed: false);
    await tap(tester, find.byKey(const Key('openRecurring')));
    await tap(tester, find.byKey(const Key('addRule')));
    await tester.enterText(find.byKey(const Key('ruleName')), 'Rent');
    await tester.enterText(find.byKey(const Key('amount')), '400');
    await tap(tester, find.byKey(const Key('saveRule')));
    expect(find.textContaining('Reminders are off'), findsOneWidget);
    expect(scheduler.permissionAsks, 1);
    final rules = await tester.runAsync(
      () => latest(c, recurringRulesProvider.future),
    );
    expect(rules, hasLength(1));
  });

  testWidgets('a rule with no reminder does not ask for permission', (
    tester,
  ) async {
    final (c, scheduler) = await start(tester);
    await tap(tester, find.byKey(const Key('openRecurring')));
    await tap(tester, find.byKey(const Key('addRule')));
    await tester.enterText(find.byKey(const Key('ruleName')), 'Rent');
    await tester.enterText(find.byKey(const Key('amount')), '400');
    await tap(tester, find.byKey(const Key('remind.off')));
    await tap(tester, find.byKey(const Key('saveRule')));
    expect(scheduler.permissionAsks, 0);
    final rules = await tester.runAsync(
      () => latest(c, recurringRulesProvider.future),
    );
    expect(rules!.single.remindDaysBefore, isNull);
  });

  testWidgets('coming back to the app after midnight makes the new day\'s '
      'occurrence', (tester) async {
    final clock = FakeClock()..now = DateTime(2026, 12, 24, 23, 50);
    final (c, _) = await start(
      tester,
      clock: clock,
      seed: (c) async {
        await c.read(accountsRepositoryProvider).ensureCashWallet('EGP');
        await seedRule(c);
      },
    );
    expect(
      await tester.runAsync(() => latest(c, pendingEntriesProvider.future)),
      isEmpty,
    );
    // The rule falls on the 25th; the app stays open past midnight.
    clock.now = DateTime(2026, 12, 25, 0, 5);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await drain(tester);
    expect(
      await tester.runAsync(() => latest(c, pendingEntriesProvider.future)),
      hasLength(1),
    );
  });

  testWidgets('swiping a Rule toward the start asks first', (tester) async {
    final (c, _) = await start(
      tester,
      seed: (c) async {
        await c.read(accountsRepositoryProvider).ensureCashWallet('EGP');
        await seedRule(c);
      },
    );
    await tap(tester, find.byKey(const Key('openRecurring')));
    await tester.drag(find.textContaining('Rent'), const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(find.text('Delete this Recurring Rule?'), findsOneWidget);
    await tap(tester, find.text('Cancel'));
    expect(find.textContaining('Rent'), findsOneWidget);
    await tester.drag(find.textContaining('Rent'), const Offset(-300, 0));
    await tester.pumpAndSettle();
    await tap(tester, find.widgetWithText(TextButton, 'Delete'));
    expect(find.textContaining('Rent'), findsNothing);
    final rules = await tester.runAsync(
      () => latest(c, recurringRulesProvider.future),
    );
    expect(rules, isEmpty);
  });

  testWidgets('confirming an estimated occurrence asks for the real amount', (
    tester,
  ) async {
    final (c, _) = await start(
      tester,
      // The day the occurrence came round: the Inbox shows nothing dated ahead.
      clock: FakeClock()..now = DateTime(2026, 12, 26, 8),
      seed: (c) async {
        await c.read(accountsRepositoryProvider).ensureCashWallet('EGP');
        await seedRule(c, estimated: true);
        await c
            .read(recurringRepositoryProvider)
            .generateDue(CalendarDay(2026, 12, 26));
      },
    );
    await tap(tester, find.byKey(const Key('openInbox')));
    expect(find.textContaining('estimate'), findsWidgets);
    await tap(tester, find.byKey(const Key('confirmPending')));
    expect(find.byKey(const Key('realAmount')), findsOneWidget);
    // Cancel leaves it waiting.
    await tap(tester, find.text('Cancel'));
    expect(find.byKey(const Key('confirmPending')), findsOneWidget);

    await tap(tester, find.byKey(const Key('confirmPending')));
    await tester.enterText(find.byKey(const Key('realAmount')), '431.50');
    await tap(tester, find.byKey(const Key('realAmountOk')));
    expect(find.byKey(const Key('confirmPending')), findsNothing);
    final balances = await tester.runAsync(
      () => c.read(accountsRepositoryProvider).watchBalances().first,
    );
    expect(
      balances!
          .firstWhere(
            (b) => b.account.id == AccountsRepository.cashWalletId('EGP'),
          )
          .balance,
      egp(-43150),
    );
  });

  for (final scale in [1.0, 1.3]) {
    testWidgets('Arabic right-to-left at 320x568, text scale $scale', (
      tester,
    ) async {
      await start(
        tester,
        arabic: true,
        textScale: scale,
        clock: FakeClock()..now = DateTime(2026, 12, 26, 8),
        seed: (c) async {
          await c.read(accountsRepositoryProvider).ensureCashWallet('EGP');
          await seedCard(c);
          await seedRule(c, estimated: true, name: 'إيجار الشقة');
          await c
              .read(recurringRepositoryProvider)
              .generateDue(CalendarDay(2026, 12, 26));
        },
      );
      expect(tester.takeException(), isNull);
      // Home: Upcoming, then the rules list, the form and the amount dialog.
      await tap(tester, find.byKey(const Key('openRecurring')));
      expect(tester.takeException(), isNull);
      await tap(tester, find.byKey(const Key('addRule')));
      await tester.ensureVisible(find.byKey(const Key('saveRule')));
      expect(tester.takeException(), isNull);
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await drain(tester);
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await drain(tester);
      await tap(tester, find.byKey(const Key('openInbox')));
      await tap(tester, find.byKey(const Key('confirmPending')));
      expect(find.byKey(const Key('realAmount')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the Upcoming card title stays on one line, Arabic, 320, 1.3x', (
    tester,
  ) async {
    await start(
      tester,
      arabic: true,
      textScale: 1.3,
      seed: (c) async {
        await c.read(accountsRepositoryProvider).ensureCashWallet('EGP');
        await seedCard(c);
      },
    );
    final title = find.textContaining('Visa');
    expect(title, findsWidgets);
    final paragraph = tester.renderObject<RenderParagraph>(
      find.descendant(of: title.first, matching: find.byType(RichText)).first,
    );
    // One line at 16 x 1.3 is about 30 high; two would be about 60.
    expect(paragraph.size.height, lessThan(40));
  });

  testWidgets('the rule form picks its Account from the AccountSheet '
      '(Arabic, 1.3x)', (tester) async {
    late String bank;
    final (c, _) = await start(
      tester,
      arabic: true,
      textScale: 1.3,
      seed: (c) async {
        await c.read(accountsRepositoryProvider).ensureCashWallet('EGP');
        bank = await c
            .read(accountsRepositoryProvider)
            .createBankAccount(name: 'CIB', currency: 'EGP');
      },
    );
    await tap(tester, find.byKey(const Key('openRecurring')));
    await tap(tester, find.byKey(const Key('addRule')));
    final field = find.descendant(
      of: find.byKey(const Key('accountField')),
      matching: find.byType(InkWell),
    );
    await tester.ensureVisible(field);
    await tester.pumpAndSettle();
    await tap(tester, field);
    expect(find.byType(AccountSheet), findsOneWidget);
    await tap(
      tester,
      find.descendant(
        of: find.byType(AccountSheet),
        matching: find.text('CIB'),
      ),
    );
    await tester.enterText(find.byKey(const Key('amount')), '100');
    await tester.enterText(find.byKey(const Key('ruleName')), 'Internet');
    await tester.ensureVisible(find.byKey(const Key('saveRule')));
    await tap(tester, find.byKey(const Key('saveRule')));
    final rules = await tester.runAsync(
      () => latest(c, recurringRulesProvider.future),
    );
    expect(rules!.single.accountId, bank);
  });

  testWidgets('the Remind chips scroll on one line in Arabic at 1.3x', (
    tester,
  ) async {
    await start(
      tester,
      arabic: true,
      textScale: 1.3,
      seed: (c) async {
        await c.read(accountsRepositoryProvider).ensureCashWallet('EGP');
      },
    );
    await tap(tester, find.byKey(const Key('openRecurring')));
    await tap(tester, find.byKey(const Key('addRule')));
    final tops = {
      for (final days in [null, 0, 1, 3, 7])
        tester.getTopLeft(find.byKey(Key('remind.${days ?? 'off'}'))).dy,
    };
    expect(tops, hasLength(1));
    expect(tester.takeException(), isNull);
  });
}
