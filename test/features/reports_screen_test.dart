import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/budgets_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/data/tables.dart';
import 'package:qirsh/domain/budget.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/coverage.dart';
import 'package:qirsh/domain/installment.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/features/budgets/budgets_providers.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

/// The Reports tab on screen (#16). Today is 13 Dec 2026.
void main() {
  CalendarDay d(int month, int day) => CalendarDay(2026, month, day);
  Money egp(int pounds) => Money(pounds * 100, 'EGP');
  final food = stableId('category/food');
  final lodging = stableId('category/lodging');

  Future<ProviderContainer> start(
    WidgetTester tester, {
    bool arabic = false,
    bool seeded = true,
  }) async {
    final c = makeContainer(
      clock: FakeClock()..now = DateTime(2026, 12, 13, 12),
    );
    await tester.runAsync(() async {
      await c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP');
      if (!seeded) return;
      final repo = c.read(entriesRepositoryProvider);
      final accounts = c.read(accountsRepositoryProvider);
      final BudgetsRepository budgets = c.read(budgetsRepositoryProvider);
      final bank = await accounts.createBankAccount(
        name: arabic ? 'البنك التجاري الدولي' : 'CIB',
        currency: 'EGP',
        openingBalance: egp(1000000),
      );
      final visa = await accounts.createCreditCard(
        name: 'Visa',
        terms: CreditCardTerms(
          limit: egp(5000000),
          statementDay: 1,
          dueDay: 25,
        ),
      );
      Future<void> spend(
        int pounds,
        CalendarDay on,
        String category, {
        Coverage? coverage,
        String? account,
      }) => repo.logExpense(
        title: 'Thing',
        accountId: account ?? bank,
        amount: egp(pounds),
        categoryId: category,
        paidDate: on,
        coverage: coverage,
      );
      await spend(1105, d(12, 3), food, account: visa);
      await spend(
        6000,
        d(11, 20),
        lodging,
        // 10 nights, 6 of them in December.
        coverage: Coverage(d(11, 27), d(12, 7), CoverageUnit.nights),
      );
      await budgets.setLimit(
        kind: LimitKind.category,
        targetId: food,
        amount: egp(1000),
      );
      await repo.logIncome(
        title: 'Salary',
        accountId: bank,
        amount: egp(2500000),
        paidDate: d(12, 1),
      );
      await repo.logTransfer(
        title: 'Savings',
        fromAccountId: null,
        toAccountId: bank,
        amount: egp(4000),
        paidDate: d(10, 1),
      );
      await c
          .read(installmentsRepositoryProvider)
          .addPlan(
            name: arabic ? 'أقساط الكمبيوتر المحمول' : 'Laptop',
            principal: egp(36000),
            rateBp: 0,
            method: FinancingMethod.flat,
            months: 12,
            firstDue: d(12, 25),
            accountId: visa,
          );
    });
    if (arabic) {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }
    await pumpQirsh(
      tester,
      c,
      textScale: arabic ? 1.3 : 1,
      phoneStorage: {'locale': arabic ? 'ar' : 'en'},
    );
    await tester.tap(find.byIcon(Icons.bar_chart));
    await settle(tester);
    return c;
  }

  String text(WidgetTester tester, Finder f) => [
    for (final t in tester.widgetList<RichText>(
      find.descendant(of: f, matching: find.byType(RichText)),
    ))
      t.text.toPlainText(),
  ].join(' | ').replaceAll(RegExp('[\u2066-\u2069]'), '');

  Future<void> show(WidgetTester tester, Key key) async {
    await tester.scrollUntilVisible(
      find.byKey(key),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await settle(tester);
  }

  testWidgets('both groupings are named, and give their own numbers', (
    tester,
  ) async {
    await start(tester);
    expect(find.text('DECEMBER BY CATEGORY · PAID DATE'), findsOneWidget);
    expect(
      text(tester, find.byKey(const Key('reportDonut'))),
      contains('1,105'),
    );
    await show(tester, Key('reportCategory.$food'));
    expect(
      text(tester, find.byKey(Key('reportCategory.$food'))),
      allOf(contains('100%'), contains('EGP 105 over limit')),
    );
    expect(find.byKey(Key('reportCategory.$lodging')), findsNothing);

    await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
    await settle(tester);
    await tester.tap(find.text('By Coverage'));
    await settle(tester);
    expect(find.text('DECEMBER BY CATEGORY · COVERAGE'), findsOneWidget);
    expect(
      text(tester, find.byKey(const Key('reportDonut'))),
      contains('4,705'),
    );
    await show(tester, Key('reportCategory.$food'));
    // A Limit is compared by Paid Date only.
    expect(
      text(tester, find.byKey(Key('reportCategory.$food'))),
      isNot(contains('limit')),
    );
  });

  testWidgets('the months go back to the first Entry and no further', (
    tester,
  ) async {
    await start(tester);
    final back = find.byKey(const Key('reportMonth.back'));
    IconButton button(String key) =>
        tester.widget<IconButton>(find.byKey(Key(key)));
    expect(button('reportMonth.next').onPressed, isNull);
    for (final month in ['November', 'October']) {
      await tester.tap(back);
      await settle(tester);
      expect(find.text(month), findsOneWidget);
    }
    expect(button('reportMonth.back').onPressed, isNull);
    expect(find.text('Nothing spent this month.'), findsOneWidget);
    expect(find.byType(PieChart), findsNothing);
  });

  testWidgets('External apart, the picked Account, and what cards owe', (
    tester,
  ) async {
    final c = await start(tester);
    await show(tester, const Key('reportExternal'));
    expect(
      tester
          .widget<Text>(find.byKey(const Key('reportExternal')))
          .data!
          .replaceAll(RegExp('[\u2066-\u2069]'), ''),
      'External inflows (EGP 4,000 in Oct) are shown apart, never as Income.',
    );
    final visa = c
        .read(balancesProvider)
        .value!
        .firstWhere((b) => b.account.name == 'Visa')
        .account
        .id;
    await show(tester, Key('reportAccount.$visa'));
    // Each month once, the edges of the chart included.
    expect(find.text('Dec'), findsOneWidget);
    await tester.tap(find.byKey(Key('reportAccount.$visa')));
    await settle(tester);
    // It owes what was spent on it in December, and nothing before.
    expect(
      [
        for (final s
            in tester
                .widget<LineChart>(find.byType(LineChart))
                .data
                .lineBarsData
                .single
                .spots)
          s.y,
      ],
      [0, 0, 0, 0, 0, -110500],
    );
    await show(tester, Key('reportOwed.$visa'));
    expect(
      text(tester, find.byKey(Key('reportOwed.$visa'))),
      allOf(contains('EGP 1,105 owed'), contains('Dec 25')),
    );
    expect(find.text('12 of 12 left'), findsOneWidget);
  });

  testWidgets('a new user sees no empty chart', (tester) async {
    await start(tester, seeded: false);
    expect(tester.takeException(), isNull);
    expect(find.text('Nothing spent this month.'), findsOneWidget);
  });

  testWidgets('it all fits a small phone in Arabic at 1.3, mirrored', (
    tester,
  ) async {
    await start(tester, arabic: true);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('حسب التغطية'));
    await settle(tester);
    expect(tester.takeException(), isNull);
    await show(tester, const Key('reportFlows'));
    // December, the only month with Income, is at the end: the left.
    final bars = tester.widget<BarChart>(find.byType(BarChart)).data;
    expect(bars.barGroups.first.barRods.last.toY, 250000000);
    expect(bars.barGroups.last.barRods.last.toY, 0);
    expect(tester.takeException(), isNull);
    for (var i = 0; i < 6; i++) {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
      await settle(tester);
      expect(tester.takeException(), isNull);
    }
  });
}
