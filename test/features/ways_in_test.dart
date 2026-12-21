import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/widgets/qirsh_sheet.dart';
import 'package:qirsh/core/widgets/rows.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/features/accounts/accounts_screen.dart';
import 'package:qirsh/features/budgets/budgets_screen.dart';
import 'package:qirsh/features/entries/add_entry_screen.dart';
import 'package:qirsh/features/entries/entries_providers.dart';
import 'package:qirsh/features/home/home_screen.dart';
import 'package:qirsh/features/installments/installment_plans_screen.dart';
import 'package:qirsh/features/installments/new_installment_screen.dart';
import 'package:qirsh/features/settings/settings_screen.dart';
import 'package:qirsh/features/stubs/stub_screen.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

void main() {
  Future<ProviderContainer> start(
    WidgetTester tester, {
    bool arabic = false,
    double textScale = 1,
  }) async {
    final c = makeContainer();
    await tester.runAsync(() async {
      await c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP');
      final food = (await latest(c, categoriesProvider.future)).first.id;
      await c
          .read(entriesRepositoryProvider)
          .logExpense(
            title: 'Coffee',
            accountId: AccountsRepository.cashWalletId('EGP'),
            amount: Money(1000, 'EGP'),
            categoryId: food,
            paidDate: CalendarDay.of(DateTime.now()),
          );
    });
    await pumpQirsh(
      tester,
      c,
      textScale: textScale,
      phoneStorage: {'locale': arabic ? 'ar' : 'en'},
    );
    return c;
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(finder, 150);
    }
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await settle(tester);
  }

  Future<void> pop(WidgetTester tester) async {
    Navigator.of(
      tester.element(find.byType(Scaffold).last),
    ).pop();
    await settle(tester);
  }

  testWidgets('the Spent card says Budgets and opens its route', (
    tester,
  ) async {
    await start(tester);
    expect(find.text('SPENT THIS MONTH'), findsOneWidget);
    expect(find.byKey(const Key('hero')), findsOneWidget);
    expect(find.text('Budgets'), findsOneWidget);
    await tap(tester, find.byKey(const Key('homeSpentCard')));
    expect(find.byType(BudgetsScreen), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text('Budgets'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('the add menu offers only the v1 entries and opens them', (
    tester,
  ) async {
    await start(tester);
    await tap(tester, find.byKey(const Key('quickEntryAdd')));
    expect(find.byType(QirshSheet), findsOneWidget);
    expect(find.text('Add Expense'), findsOneWidget);
    expect(find.text('New Installment Plan'), findsOneWidget);
    expect(find.text('New Trip'), findsOneWidget);
    expect(find.text('Scan a receipt'), findsNothing);
    expect(find.text('Split a bill'), findsNothing);
    await tap(tester, find.byKey(const Key('addMenu.trip')));
    expect(find.byType(StubScreen), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text('New Trip'),
      ),
      findsOneWidget,
    );
    await pop(tester);
    await tap(tester, find.byKey(const Key('quickEntryAdd')));
    await tap(tester, find.byKey(const Key('addMenu.installment')));
    expect(find.byType(NewInstallmentScreen), findsOneWidget);
    await pop(tester);
    await tap(tester, find.byKey(const Key('quickEntryAdd')));
    await tap(tester, find.byKey(const Key('addMenu.expense')));
    expect(find.byType(AddEntryScreen), findsOneWidget);
  });

  testWidgets('Settings opens Budgets and keeps unbuilt rows disabled', (
    tester,
  ) async {
    await start(tester);
    await tap(tester, find.byKey(const Key('openSettings')));
    expect(find.byType(SettingsScreen), findsOneWidget);
    final budgets = find.byKey(const Key('settingsBudgets'));
    await tester.scrollUntilVisible(budgets, 150);
    expect(tester.widget<NavRow>(budgets).enabled, isTrue);
    await tap(tester, budgets);
    expect(find.byType(BudgetsScreen), findsOneWidget);
    await pop(tester);
    final plans = find.byKey(const Key('settingsInstallmentPlans'));
    await tester.scrollUntilVisible(plans, 150);
    expect(tester.widget<NavRow>(plans).enabled, isTrue);
    await tap(tester, plans);
    expect(find.byType(InstallmentPlansScreen), findsOneWidget);
    await pop(tester);
    // No v2 entry points yet.
    expect(find.text('People'), findsNothing);
    expect(find.text('On-device models'), findsNothing);
    expect(find.text('Bank Messages'), findsNothing);
    // App Lock and Backup stay disabled until #17 and #18.
    final lock = find.byKey(const Key('settingsAppLock'));
    await tester.scrollUntilVisible(lock, 150);
    expect(tester.widget<NavRow>(lock).enabled, isFalse);
  });

  testWidgets('Accounts offers New Installment Plan and opens its route', (
    tester,
  ) async {
    await start(tester);
    await tester.tap(
      find.byTooltip(
        tester.any(find.byTooltip('Accounts')) ? 'Accounts' : 'الحسابات',
      ),
    );
    await settle(tester);
    expect(find.byType(AccountsScreen), findsOneWidget);
    final row = find.byKey(const Key('accountsNewInstallmentPlan'));
    await tester.scrollUntilVisible(row, 150);
    expect(find.text('INSTALLMENT PLANS'), findsOneWidget);
    await tap(tester, row);
    expect(find.byType(NewInstallmentScreen), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text('New Installment Plan'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('the ways in fit Arabic, right-to-left, at 1.3x', (
    tester,
  ) async {
    await start(tester, arabic: true, textScale: 1.3);
    expect(find.byType(HomeScreen), findsOneWidget);
    await tap(tester, find.byKey(const Key('homeSpentCard')));
    expect(find.byType(BudgetsScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    await pop(tester);
    await tap(tester, find.byKey(const Key('quickEntryAdd')));
    expect(find.byType(QirshSheet), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tapAt(const Offset(2, 2));
    await settle(tester);
    await tap(tester, find.byKey(const Key('openSettings')));
    final plans = find.byKey(const Key('settingsInstallmentPlans'));
    await tester.scrollUntilVisible(plans, 150);
    expect(tester.takeException(), isNull);
  });
}
