import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/widgets/pill_button.dart';
import 'package:qirsh/core/widgets/qirsh_sheet.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/budget.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/features/budgets/budgets_providers.dart';
import 'package:qirsh/features/budgets/budgets_screen.dart';
import 'package:qirsh/features/entries/entries_providers.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

Money egp(int pounds) => Money(pounds * 100, 'EGP');
final today = CalendarDay(2026, 12, 13);

Future<void> tap(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      100,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await settle(tester);
}

/// A widget's text without the isolates money is written in, so a test can
/// read "EGP 260 left" in either language.
String plainOf(Widget widget) {
  if (widget is! Text) return '';
  final text = widget.data ?? widget.textSpan?.toPlainText() ?? '';
  return text.replaceAll(RegExp('[\u2066-\u2069]'), '');
}

bool shown(WidgetTester tester, String text) =>
    tester.widgetList<Text>(find.byType(Text)).any((w) => plainOf(w).contains(text));

Text textWidget(WidgetTester tester, String text) =>
    tester.widgetList<Text>(find.byType(Text)).firstWhere((w) => plainOf(w).contains(text));

void main() {
  Future<ProviderContainer> start(
    WidgetTester tester, {
    bool arabic = false,
    FakeRateSource? rates,
    Future<void> Function(ProviderContainer c)? seed,
  }) async {
    final c = makeContainer(
      clock: FakeClock()..now = DateTime(2026, 12, 13, 9),
      rates: rates,
    );
    await tester.runAsync(() async {
      await c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP');
      await seed?.call(c);
    });
    await pumpQirsh(
      tester,
      c,
      textScale: arabic ? 1.3 : 1,
      phoneStorage: {'locale': arabic ? 'ar' : 'en'},
    );
    return c;
  }

  Future<void> openBudgetsFromHome(WidgetTester tester) async {
    await tap(tester, find.byKey(const Key('homeSpentCard')));
    expect(find.byType(BudgetsScreen), findsOneWidget);
  }

  String budgetLineText(WidgetTester tester) =>
      plainOf(tester.widget<Text>(find.byKey(const Key('budgetRemaining'))));

  testWidgets('Budget has an empty state, and the Monthly Budget is set, '
      'edited and removed', (tester) async {
    await start(tester);
    await openBudgetsFromHome(tester);
    expect(find.text('Budgets'), findsWidgets);
    expect(find.text('No budget yet'), findsOneWidget);
    expect(find.byKey(const Key('setMonthlyBudget')), findsOneWidget);
    expect(find.byKey(const Key('addCategoryLimit')), findsOneWidget);

    await tap(tester, find.byKey(const Key('setMonthlyBudget')));
    expect(find.byType(QirshSheet), findsOneWidget);
    await tester.enterText(find.byKey(const Key('budgetAmount')), '12000');
    await tester.pump();
    await tap(tester, find.byKey(const Key('saveBudget')));
    expect(find.byType(QirshSheet), findsNothing);
    expect(find.byKey(const Key('budgetRemaining')), findsOneWidget);
    expect(budgetLineText(tester), contains('EGP 12,000 left'));

    // Edit it: the sheet opens filled in.
    await tap(tester, find.byKey(const Key('editBudget')));
    final amount = tester.widget<TextFormField>(
      find.byKey(const Key('budgetAmount')),
    );
    expect(amount.controller!.text, '12,000.00');
    await tester.enterText(find.byKey(const Key('budgetAmount')), '9000');
    await tester.pump();
    await tap(tester, find.byKey(const Key('saveBudget')));
    expect(find.byKey(const Key('budgetRemaining')), findsOneWidget);
    expect(budgetLineText(tester), contains('EGP 9,000 left'));

    // Remove it: back to the empty state.
    await tap(tester, find.byKey(const Key('editBudget')));
    await tap(tester, find.byKey(const Key('removeBudget')));
    expect(find.text('No budget yet'), findsOneWidget);
  });

  testWidgets('a Category Limit is added, shows spending, turns amber over, '
      'and is removed', (tester) async {
    await start(
      tester,
      seed: (c) async {
        final categories = await latest(c, categoriesProvider.future);
        final food = categories.firstWhere((x) => x.builtIn == 'food').id;
        await c
            .read(entriesRepositoryProvider)
            .logExpense(
              title: 'Lunch',
              accountId: AccountsRepository.cashWalletId('EGP'),
              amount: egp(1240),
              categoryId: food,
              paidDate: today,
            );
      },
    );
    await openBudgetsFromHome(tester);
    await tap(tester, find.byKey(const Key('addCategoryLimit')));
    expect(find.text('New limit'), findsOneWidget);
    // With no part yet, Save is off.
    expect(
      tester
          .widget<PillButton>(find.byKey(const Key('saveLimit')))
          .onPressed,
      isNull,
    );
    await tester.enterText(find.byKey(const Key('limitAmount')), '1500');
    await tester.pump();
    await tap(tester, find.byKey(const Key('limitTarget')));
    await tap(tester, find.text('Food'));
    expect(shown(tester, 'This month: EGP 1,240 spent'), isTrue);
    await tap(tester, find.byKey(const Key('saveLimit')));

    expect(find.text('Food'), findsOneWidget);
    expect(shown(tester, 'EGP 260 left'), isTrue);
    expect(shown(tester, 'EGP 1,240 of 1,500'), isTrue);
    expect(find.text('83%'), findsOneWidget);

    // Over the Limit: amber, and it says how much over.
    await tap(tester, find.text('Food'));
    expect(find.text('Limit for Food'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('limitAmount')), '1000');
    await tester.pump();
    await tap(tester, find.byKey(const Key('saveLimit')));
    expect(shown(tester, 'EGP 240 over'), isTrue);
    final over = textWidget(tester, 'EGP 240 over');
    final scheme = Theme.of(
      tester.element(find.byType(BudgetsScreen)),
    ).colorScheme;
    expect(over.style!.color, scheme.error);

    await tap(tester, find.text('Food'));
    await tap(tester, find.byKey(const Key('removeLimit')));
    expect(find.text('Food'), findsNothing);
    expect(find.text('No budget yet'), findsOneWidget);
  });

  testWidgets('a Tag Limit names its Tag and counts tagged spending', (
    tester,
  ) async {
    late String tag;
    await start(
      tester,
      seed: (c) async {
        final categories = await latest(c, categoriesProvider.future);
        final food = categories.firstWhere((x) => x.builtIn == 'food').id;
        tag = await c.read(tagsRepositoryProvider).add('takeaway');
        await c
            .read(entriesRepositoryProvider)
            .logExpense(
              title: 'Takeaway',
              accountId: AccountsRepository.cashWalletId('EGP'),
              amount: egp(610),
              categoryId: food,
              paidDate: today,
              tagIds: {tag},
            );
        // A budget makes the Budgets screen show its sections, Tags included.
        await c
            .read(budgetsRepositoryProvider)
            .setMonthlyBudget(month: monthKey(today), amount: egp(12000));
      },
    );
    await openBudgetsFromHome(tester);
    await tap(tester, find.byKey(const Key('addTagLimit')));
    await tester.enterText(find.byKey(const Key('limitAmount')), '800');
    await tester.pump();
    await tap(tester, find.byKey(const Key('limitTarget')));
    await tap(tester, find.text('takeaway'));
    await tap(tester, find.byKey(const Key('saveLimit')));
    await tester.scrollUntilVisible(
      find.byKey(const Key('addTagLimit')),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('takeaway \u00b7 Tag'), findsOneWidget);
    expect(shown(tester, 'EGP 190 left'), isTrue);
    expect(shown(tester, 'EGP 610 of 800'), isTrue);
    expect(find.text('76%'), findsOneWidget);
  });

  testWidgets('Home shows the Monthly Budget hero, its Pending stripe and the '
      'Category Limits', (tester) async {
    await start(tester, seed: _designSeed);
    expect(
      plainOf(tester.widget<Text>(find.byKey(const Key('homeBudgetOf')))),
      'of EGP 12,000 Monthly Budget',
    );
    expect(
      plainOf(tester.widget<Text>(find.byKey(const Key('homeBudgetLeft')))),
      'EGP 4,150 left \u00b7 Try not to spend over EGP 218 a day to stay within budget',
    );
    expect(
      plainOf(tester.widget<Text>(find.byKey(const Key('homeBudgetStriped')))),
      'Striped: EGP 1,640 projected from Pending, not counted as spent',
    );
    // The Category Limits block: no Tag rows, an Edit link, and the footnote.
    await tester.scrollUntilVisible(
      find.byKey(const Key('homeEditBudgets')),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('CATEGORY LIMITS'), findsOneWidget);
    expect(find.byKey(const Key('homeEditBudgets')), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('Confirmed spending only'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(shown(tester, 'EGP 820 left'), isTrue);
    expect(shown(tester, 'EGP 360 left'), isTrue);
    expect(shown(tester, 'EGP 105 over'), isTrue);
    expect(shown(tester, 'projected, Pending'), isTrue);
    expect(shown(tester, 'EGP 240 projected'), isTrue);
    expect(shown(tester, 'takeaway'), isFalse);
    expect(
      shown(tester, 'Confirmed spending only. Refunds lower their Category'),
      isTrue,
    );
    final over = textWidget(tester, 'EGP 105 over');
    final scheme = Theme.of(
      tester.element(find.byType(Scaffold).first),
    ).colorScheme;
    expect(over.style!.color, scheme.error);

    // The card opens Budgets, with every Limit row.
    await tester.scrollUntilVisible(
      find.byKey(const Key('homeSpentCard')),
      -150,
      scrollable: find.byType(Scrollable).first,
    );
    await tap(tester, find.byKey(const Key('homeSpentCard')));
    expect(find.byType(BudgetsScreen), findsOneWidget);
    expect(budgetLineText(tester), contains('EGP 4,150 left'));
    expect(budgetLineText(tester), contains('EGP 7,850 spent'));
    await tester.scrollUntilVisible(
      find.text('takeaway \u00b7 Tag'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('takeaway \u00b7 Tag'), findsOneWidget);
    expect(shown(tester, 'EGP 190 left'), isTrue);
  });

  testWidgets('Budgets and Home fit Arabic, right-to-left, at 1.3x', (
    tester,
  ) async {
    await start(tester, arabic: true, seed: _designSeed);
    expect(shown(tester, 'من الميزانية الشهرية'), isTrue);
    expect(tester.takeException(), isNull);
    await tap(tester, find.byKey(const Key('homeSpentCard')));
    expect(find.byType(BudgetsScreen), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(BudgetsScreen))),
      TextDirection.rtl,
    );
    await tap(tester, find.byKey(const Key('editBudget')));
    expect(find.byType(QirshSheet), findsOneWidget);
    expect(find.text('كل شهر'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tapAt(const Offset(2, 2));
    await settle(tester);
    await tester.scrollUntilVisible(
      find.text('حدود الفئات'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('حدود الفئات'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('إضافة حد فئة'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(tester.takeException(), isNull);
    await tap(tester, find.text('إضافة حد فئة'));
    expect(find.text('حد جديد'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tap(tester, find.byKey(const Key('limitTarget')));
    expect(tester.takeException(), isNull);
    await tester.tapAt(const Offset(2, 2));
    await settle(tester);
    await tester.tapAt(const Offset(2, 2));
    await settle(tester);
    expect(tester.takeException(), isNull);
  });
}

/// The canvas Home (`Main`) and Budgets (`BudgetSet`): EGP 12,000 Monthly
/// Budget, EGP 7,850 confirmed this month in seven Categories, EGP 1,640
/// Pending, five Category Limits (one over) and a Tag Limit.
Future<void> _designSeed(ProviderContainer c) async {
  final categories = await latest(c, categoriesProvider.future);
  String cat(String key) => categories.firstWhere((x) => x.builtIn == key).id;
  final tags = c.read(tagsRepositoryProvider);
  final takeaway = await tags.add('takeaway');
  final entries = c.read(entriesRepositoryProvider);
  final wallet = AccountsRepository.cashWalletId('EGP');
  Future<void> spend(
    String title,
    int pounds,
    String category, {
    Set<String> tagIds = const {},
  }) => entries.logExpense(
    title: title,
    accountId: wallet,
    amount: egp(pounds),
    categoryId: cat(category),
    paidDate: today,
    tagIds: tagIds,
  );
  await spend('Groceries', 2180, 'groceries');
  await spend('Bills', 1640, 'bills_utilities');
  await spend('Lunch', 630, 'food');
  await spend('Takeaway', 610, 'food', tagIds: {takeaway});
  await spend('Transport', 920, 'transport');
  await spend('Shopping', 1105, 'shopping');
  await spend('Health', 450, 'health');
  await spend('Cinema', 315, 'entertainment');
  // Pending: EGP 1,400 without a Limit, EGP 240 on Bills (which has one).
  await entries.logPendingExpense(
    title: 'Dentist',
    accountId: wallet,
    amount: egp(1400),
    categoryId: cat('health'),
    paidDate: today,
  );
  await entries.logPendingExpense(
    title: 'Electricity',
    accountId: wallet,
    amount: egp(240),
    categoryId: cat('bills_utilities'),
    paidDate: today,
  );
  final budgets = c.read(budgetsRepositoryProvider);
  final month = monthKey(today);
  await budgets.setMonthlyBudget(month: month, amount: egp(12000));
  Future<void> limit(String key, int pounds) => budgets.setLimit(
    kind: LimitKind.category,
    targetId: cat(key),
    amount: egp(pounds),
  );
  await limit('groceries', 3000);
  await limit('bills_utilities', 2000);
  await limit('food', 1500);
  await limit('transport', 1200);
  await limit('shopping', 1000);
  await budgets.setLimit(
    kind: LimitKind.tag,
    targetId: takeaway,
    amount: egp(800),
  );
}
