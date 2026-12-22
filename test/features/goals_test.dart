import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/widgets/account_sheet.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/goals_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/account.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/features/entries/add_entry_screen.dart';
import 'package:qirsh/features/entries/entries_providers.dart';
import 'package:qirsh/features/goals/goal_form_screen.dart';
import 'package:qirsh/features/goals/goal_screen.dart';
import 'package:qirsh/features/goals/goal_widgets.dart';
import 'package:qirsh/features/goals/goals_providers.dart';
import 'package:qirsh/features/goals/goals_screen.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

Money egp(int units) => Money(units * 100, 'EGP');
Money usd(int units) => Money(units * 100, 'USD');
CalendarDay day(String text) => CalendarDay.parse(text);

/// A Text (or rich Text) that says [text], whatever isolates are in it.
Finder says(String text) => find.byWidgetPredicate((w) {
  if (w is! Text) return false;
  final said = (w.data ?? w.textSpan!.toPlainText()).replaceAll(
    RegExp('[\u2066-\u2069]'),
    '',
  );
  return said.contains(text);
}, description: 'says "$text"');

void main() {
  late String cib;
  final cash = AccountsRepository.cashWalletId('EGP');

  /// 22 December 2026, CIB with EGP 50,000.
  Future<ProviderContainer> phone(WidgetTester tester) async {
    final c = makeContainer(
      clock: FakeClock()..now = DateTime.utc(2026, 12, 22, 9),
      rates: FakeRateSource()
        ..rates['EGP>USD'] = '0.02028397'
        ..rates['USD>EGP'] = '49.3',
    );
    await tester.runAsync(() async {
      await c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP');
      await c
          .read(accountsRepositoryProvider)
          .createBankAccountWithCards(
            name: 'CIB',
            currency: 'EGP',
            openingBalance: egp(50000),
            cards: const [],
          );
      cib = (await latest(
        c,
        balancesProvider.future,
      )).firstWhere((b) => b.account.name == 'CIB').account.id;
    });
    return c;
  }

  Future<GoalFacts> addGoal(
    WidgetTester tester,
    ProviderContainer c,
    String name, {
    required Money target,
    required String date,
    Money? affordable,
    bool inCib = true,
    Map<String, int> moves = const {},
  }) async => (await tester.runAsync(() async {
    final id = await c
        .read(goalsRepositoryProvider)
        .create(
          name: name,
          target: target,
          date: day(date),
          affordable: affordable,
          keptIn: 'EGP',
          parentId: inCib ? cib : null,
        );
    Future<GoalFacts> facts() async => (await latest(
      c,
      goalsProvider.future,
    )).firstWhere((g) => g.goal.id == id);
    final account = (await facts()).goal.accountId;
    for (final MapEntry(key: on, value: units) in moves.entries) {
      await c
          .read(entriesRepositoryProvider)
          .logTransfer(
            title: name,
            fromAccountId: units > 0 ? cib : account,
            toAccountId: units > 0 ? account : cib,
            amount: egp(units.abs()),
            paidDate: day(on),
          );
    }
    await pumpEventQueue();
    return facts();
  }))!;

  Future<GoalFacts> vietnam(
    WidgetTester tester,
    ProviderContainer c, {
    int december = 2000,
  }) => addGoal(
    tester,
    c,
    'Vietnam',
    target: egp(20000),
    date: '2027-03-22',
    affordable: egp(1500),
    moves: {'2026-10-05': 8000, '2026-11-05': 4000, '2026-12-05': december},
  );

  Future<void> open(
    WidgetTester tester,
    ProviderContainer c, {
    String language = 'en',
    double textScale = 1.3,
  }) => pumpQirsh(
    tester,
    c,
    textScale: textScale,
    phoneStorage: {'locale': language},
  );

  Future<void> tap(WidgetTester tester, Finder finder) async {
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        finder,
        150,
        scrollable: find.byType(Scrollable).last,
      );
    }
    await tester.ensureVisible(finder.first);
    await tester.pumpAndSettle();
    await tester.tap(finder.first);
    await settle(tester);
  }

  /// The field itself: the middle of a captioned one can be its caption.
  Finder inkIn(String key) =>
      find.descendant(of: find.byKey(Key(key)), matching: find.byType(InkWell));

  Future<void> push(WidgetTester tester, Widget page) async {
    Navigator.of(tester.element(find.byType(Scaffold).last))
        .push(MaterialPageRoute<void>(builder: (_) => page));
    await settle(tester);
  }

  Future<void> type(WidgetTester tester, String key, String text) async {
    final field = find.descendant(
      of: find.byKey(Key(key)),
      matching: find.byType(EditableText),
    );
    await tester.ensureVisible(field);
    await tester.enterText(field, text);
    await settle(tester);
  }

  Future<List<GoalFacts>> goals(
    WidgetTester tester,
    ProviderContainer c,
  ) async => (await tester.runAsync(() => latest(c, goalsProvider.future)))!;

  Color colourOf(WidgetTester tester, Finder finder) =>
      tester.widget<Text>(finder.first).style!.color!;

  testWidgets('a card says how a Goal stands, the ones behind first', (
    tester,
  ) async {
    final c = await phone(tester);
    await vietnam(tester, c);
    await addGoal(
      tester,
      c,
      'House',
      target: egp(24000),
      date: '2027-06-30',
      moves: {'2026-12-01': 100},
    );
    await addGoal(
      tester,
      c,
      'Laptop',
      target: egp(5000),
      date: '2026-11-15',
      moves: {'2026-10-01': 4200},
    );
    await addGoal(
      tester,
      c,
      'Bike',
      target: egp(1000),
      date: '2027-01-15',
      moves: {'2026-10-01': 1000},
    );
    await open(tester, c);
    await push(tester, const GoalsScreen());

    final scheme = Theme.of(tester.element(find.byType(GoalsScreen)))
        .colorScheme;
    expect(says('BEHIND'), findsOneWidget);
    // House needs 3,429 a month: 24,000 over 7 months, rounded up.
    expect(says('EGP 3,329 short this month'), findsOneWidget);
    expect(colourOf(tester, says('EGP 3,329 short this month')), scheme.error);
    expect(says('EGP 4,200 of 5,000 · was due Nov 15, 2026'), findsOneWidget);
    expect(says('EGP 800 left · Pick a new date'), findsOneWidget);

    await tester.scrollUntilVisible(
      says('This month: EGP 2,000 of 2,000'),
      150,
      scrollable: find.byType(Scrollable).last,
    );
    expect(says('EGP 14,000 of 20,000 by Mar 22, 2027'), findsOneWidget);
    await tester.scrollUntilVisible(
      says('EGP 1,000 of 1,000'),
      150,
      scrollable: find.byType(Scrollable).last,
    );
    expect(says('Reached'), findsWidgets);
    expect(
      [for (final g in c.read(goalProgressProvider)) g.goal.name],
      ['Laptop', 'House', 'Vietnam', 'Bike'],
    );
  });

  testWidgets('with no Goal the list offers one; Home shows nothing', (
    tester,
  ) async {
    final c = await phone(tester);
    await open(tester, c);
    expect(find.text('GOALS'), findsNothing);
    await push(tester, const GoalsScreen());
    expect(says('No Goals yet'), findsOneWidget);
    await tap(tester, find.byKey(const Key('addGoal')));
    expect(find.byType(GoalFormScreen), findsOneWidget);
  });

  testWidgets('a Goal shows on Home, and its card opens it', (tester) async {
    final c = await phone(tester);
    final goal = (await vietnam(tester, c)).goal;
    await open(tester, c);
    await tap(tester, find.byKey(Key('goal.${goal.id}')));
    expect(find.byType(GoalScreen), findsOneWidget);
    expect(says('Goal Account in CIB'), findsOneWidget);
    expect(says('of EGP 20,000 by Mar 22, 2027'), findsOneWidget);
    expect(says("This month's amount has arrived"), findsOneWidget);
    expect(
      says('Set on Dec 1: EGP 8,000 left over 4 months, December to March.'),
      findsOneWidget,
    );
    expect(says('From CIB'), findsNWidgets(3));
    expect(says('Put money in'), findsOneWidget);
    // On track: the plan is not in question.
    expect(find.byType(PlanFixRow), findsNothing);
  });

  testWidgets('a new Goal is made under an Account, in its currency', (
    tester,
  ) async {
    final c = await phone(tester);
    await open(tester, c);
    await tap(tester, find.byKey(const Key('quickEntryAdd')));
    await tap(tester, find.byKey(const Key('addMenu.goal')));
    FilledButton save() => tester.widget<FilledButton>(
      find.descendant(
        of: find.byKey(const Key('saveGoal')),
        matching: find.byType(FilledButton),
      ),
    );
    expect(save().onPressed, isNull);
    await type(tester, 'goalName', 'House');
    await type(tester, 'goalTarget', '24000');
    await tap(tester, inkIn('goalDate'));
    // The picker opens on today, the 22nd: next month's 30th.
    await tester.tap(find.byIcon(Icons.chevron_right).last);
    await settle(tester);
    await tester.tap(find.text('30').last);
    await tester.tap(find.text('OK'));
    await settle(tester);
    expect(says('Needs EGP 12,000 a month'), findsOneWidget);
    expect(says('2 months, December and January'), findsOneWidget);

    await tap(tester, inkIn('goalParent'));
    // Only a Bank Account or a Cash Wallet can hold a Goal.
    await tap(tester, find.byKey(Key('account.$cib')));
    // It can be taken off again.
    await tap(tester, inkIn('goalParent'));
    await tap(tester, find.byKey(const Key('account.none')));
    expect(find.textContaining('makes a Goal Account for it'), findsOneWidget);
    await tap(tester, inkIn('goalParent'));
    await tap(tester, find.byKey(Key('account.$cib')));
    expect(says('EGP, like CIB'), findsOneWidget);
    expect(says('inside CIB'), findsOneWidget);
    await tap(tester, find.byKey(const Key('saveGoal')));
    expect(find.byType(GoalFormScreen), findsNothing);
    final saved = (await goals(tester, c)).single.goal;
    expect(saved.name, 'House');
    expect(saved.target, egp(24000));
    expect(saved.date, day('2027-01-30'));
    expect(saved.parentId, cib);
    expect(saved.affordable, isNull);
  });

  group('a plan that asks for too much', () {
    Future<ProviderContainer> edit(WidgetTester tester) async {
      final c = await phone(tester);
      final goal = (await vietnam(tester, c)).goal;
      await open(tester, c);
      await push(tester, GoalFormScreen(goal: goal));
      expect(says('Kept in EGP, under CIB'), findsOneWidget);
      await tap(tester, find.byKey(const Key('saveGoal')));
      expect(
        says('Vietnam needs EGP 2,000 a month to be ready by Mar 22, 2027.'),
        findsOneWidget,
      );
      expect(says('6 months at EGP 1,500 a month'), findsOneWidget);
      return c;
    }

    testWidgets('can move the date', (tester) async {
      final c = await edit(tester);
      await tap(tester, find.byKey(const Key('fixDate')));
      final goal = (await goals(tester, c)).single.goal;
      expect(goal.date, day('2027-05-22'));
      expect(goal.affordable, egp(1500));
    });

    testWidgets('can put in more', (tester) async {
      final c = await edit(tester);
      await tap(tester, find.byKey(const Key('fixAmount')));
      final goal = (await goals(tester, c)).single.goal;
      expect(goal.date, day('2027-03-22'));
      expect(goal.affordable, egp(2000));
    });

    testWidgets('can be saved as it is', (tester) async {
      final c = await edit(tester);
      await tap(tester, find.byKey(const Key('saveAsIs')));
      expect(find.byType(GoalFormScreen), findsNothing);
      final goal = (await goals(tester, c)).single.goal;
      expect(goal.date, day('2027-03-22'));
      expect(goal.affordable, egp(1500));
    });
  });

  testWidgets('a Goal that is behind offers what is short, then both fixes', (
    tester,
  ) async {
    final c = await phone(tester);
    final goal = (await vietnam(tester, c, december: 500)).goal;
    await open(tester, c);
    await push(tester, GoalScreen(goalId: goal.id));
    expect(says('EGP 1,500 short this month'), findsOneWidget);
    expect(find.byType(PlanFixRow), findsNWidgets(2));
    await tap(tester, find.byKey(const Key('putMoneyIn')));
    expect(find.byType(AddEntryScreen), findsOneWidget);
    // Already filled in: from CIB, into Vietnam, what is short.
    expect(find.text('1,500.00'), findsOneWidget);
    expect(
      says('Vietnam will be on track: EGP 2,000 of 2,000'),
      findsOneWidget,
    );
    await tap(tester, find.text('Save'));
    expect(says("This month's amount has arrived"), findsOneWidget);
    final entry = (await tester.runAsync(
      () => latest(c, entryItemsProvider.future),
    ))!.first;
    expect(entry.type, EntryType.transfer);
    expect(entry.title, 'Vietnam');
    expect(entry.legs.first.accountId, cib);
  });

  testWidgets('taking money out says the Goal will be behind', (tester) async {
    final c = await phone(tester);
    final goal = (await vietnam(tester, c)).goal;
    await open(tester, c);
    await push(tester, GoalScreen(goalId: goal.id));
    await tap(tester, find.byKey(const Key('takeMoneyOut')));
    await type(tester, 'amount', '3000');
    expect(
      says(
        'Vietnam goes down to EGP 11,000 and will be behind, '
        'EGP 3,000 short this month.',
      ),
      findsOneWidget,
    );
    await tap(tester, find.text('Save'));
    final facts = (await goals(tester, c)).single;
    expect(facts.balance, egp(11000));
    expect(says('EGP 1,000 taken out'), findsOneWidget);
    expect(says('Behind'), findsOneWidget);
  });

  testWidgets('From and To swap round', (tester) async {
    final c = await phone(tester);
    final goal = (await vietnam(tester, c)).goal;
    await open(tester, c);
    await push(tester, GoalScreen(goalId: goal.id));
    await tap(tester, find.byKey(const Key('takeMoneyOut')));
    Finder within(String key, String text) =>
        find.descendant(of: find.byKey(Key(key)), matching: find.text(text));
    expect(within('fromAccountField', 'Vietnam'), findsOneWidget);
    expect(within('toAccountField', 'CIB'), findsOneWidget);
    await tap(tester, find.byKey(const Key('swapAccounts')));
    expect(within('fromAccountField', 'CIB'), findsOneWidget);
    expect(within('toAccountField', 'Vietnam'), findsOneWidget);
  });

  testWidgets('a Goal is never on an Expense, nor a silent default', (
    tester,
  ) async {
    final c = await phone(tester);
    final facts = await vietnam(tester, c);
    final row = find.byKey(Key('account.${facts.goal.accountId}'));
    await open(tester, c);
    await openAddExpense(tester);
    await tap(tester, inkIn('accountField'));
    expect(find.byType(AccountSheet), findsOneWidget);
    expect(find.byKey(Key('account.$cib')), findsOneWidget);
    expect(row, findsNothing);
    await tester.tapAt(const Offset(5, 5));
    await settle(tester);
    // A Transfer offers it, under where it is kept.
    await tap(tester, find.byKey(const Key('kind.transfer')));
    expect(
      find.descendant(
        of: find.byKey(const Key('toAccountField')),
        matching: find.text('CIB'),
      ),
      findsOneWidget,
    );
    await tap(tester, inkIn('fromAccountField'));
    await tester.scrollUntilVisible(
      row,
      100,
      scrollable: find.byType(Scrollable).last,
    );
    expect(says('In CIB'), findsOneWidget);
    await tap(tester, row);
    // Back to an Expense: it is paid from the everyday wallet again.
    await tap(tester, find.byKey(const Key('kind.expense')));
    expect(
      find.descendant(
        of: find.byKey(const Key('accountField')),
        matching: find.text('Cash'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a Transfer with nowhere to go is not saved as External', (
    tester,
  ) async {
    final c = makeContainer();
    await tester.runAsync(
      () => c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP'),
    );
    final wallet = (await tester.runAsync(
      () => latest(c, balancesProvider.future),
    ))!.single.account;
    await open(tester, c);
    await push(tester, AddEntryScreen(account: wallet, startAsTransfer: true));
    await type(tester, 'amount', '100');
    await type(tester, 'title', 'Move');
    await tap(tester, find.text('Save'));
    expect(find.byType(AddEntryScreen), findsOneWidget);
    final entries = await tester.runAsync(
      () => latest(c, entryItemsProvider.future),
    );
    expect(entries, isEmpty);
  });

  testWidgets('a Goal in another currency is shown at the latest rate', (
    tester,
  ) async {
    final c = await phone(tester);
    final japan = (await addGoal(
      tester,
      c,
      'Japan',
      target: usd(1500),
      date: '2027-08-31',
      inCib: false,
      moves: {'2026-11-05': 17255, '2026-12-05': 7395},
    )).goal;
    await open(tester, c);
    await push(tester, const GoalsScreen());
    expect(says('≈ USD 500 of 1,500 by Aug 31, 2027'), findsOneWidget);
    expect(says('This month: ≈ USD 150 of 128'), findsOneWidget);
    await tap(tester, find.byKey(Key('goal.${japan.id}')));
    expect(says('Goal Account · kept in EGP'), findsOneWidget);
    expect(says('Really holds'), findsOneWidget);
    expect(says('EGP 24,650.00'), findsOneWidget);
    expect(says('1 USD = EGP 49.30'), findsOneWidget);
  });

  testWidgets('Accounts puts a Goal under its Account and adds it up', (
    tester,
  ) async {
    final c = await phone(tester);
    final under = (await vietnam(tester, c)).goal;
    final own = (await addGoal(
      tester,
      c,
      'Rainy day',
      target: egp(9000),
      date: '2027-12-01',
      inCib: false,
      moves: {'2026-12-05': 6300},
    )).goal;
    await open(tester, c);
    await tester.tap(find.byTooltip('Accounts'));
    await settle(tester);
    // 50,000 less what went into both Goals.
    expect(says('+ EGP 14,000 in Goals'), findsOneWidget);
    expect(says('Total EGP 43,700'), findsOneWidget);
    expect(find.byKey(Key('goalUnder.${under.id}')), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(Key('goalRow.${own.id}')),
      150,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.byKey(Key('goalRow.${under.id}')), findsNothing);
    expect(says('All 2'), findsOneWidget);
    await tap(tester, find.byKey(const Key('accountsNewGoal')));
    expect(find.byType(GoalFormScreen), findsOneWidget);
  });

  testWidgets('a Goal with money can only be emptied; an empty one goes', (
    tester,
  ) async {
    final c = await phone(tester);
    final goal = (await vietnam(tester, c)).goal;
    // A bank that would be picked before CIB, where this Goal's money is.
    await tester.runAsync(
      () => c
          .read(accountsRepositoryProvider)
          .createBankAccount(name: 'ABK', currency: 'EGP'),
    );
    await open(tester, c);
    await push(tester, GoalScreen(goalId: goal.id));
    await tap(tester, find.byKey(const Key('editGoal')));
    await tap(tester, find.byKey(const Key('deleteGoal')));
    expect(says('Empty Vietnam first'), findsOneWidget);
    await tap(tester, find.text('Move money'));
    await type(tester, 'amount', '14000');
    await type(tester, 'title', 'Back');
    await tap(tester, find.text('Save'));
    await tap(tester, find.byKey(const Key('deleteGoal')));
    expect(says('Delete Vietnam?'), findsOneWidget);
    await tap(tester, find.text('Delete'));
    expect(find.byType(GoalScreen), findsNothing);
    expect(await goals(tester, c), isEmpty);
    final accounts = (await tester.runAsync(
      () => latest(c, allBalancesProvider.future),
    ))!;
    expect(
      accounts.where((b) => b.account.type == AccountType.goalAccount),
      isEmpty,
    );
    expect(accounts.map((b) => b.account.id), containsAll([cib, cash]));
    expect(
      accounts.firstWhere((b) => b.account.id == cib).balance,
      egp(50000),
    );
  });

  testWidgets('a Reached Goal needs nothing more and is never warned about', (
    tester,
  ) async {
    final c = await phone(tester);
    final goal = (await vietnam(tester, c, december: 8000)).goal;
    await open(tester, c);
    await push(tester, GoalFormScreen(goal: goal));
    expect(find.byKey(const Key('goalNeeds')), findsNothing);
    await tap(tester, find.byKey(const Key('saveGoal')));
    expect(find.byType(GoalFormScreen), findsNothing);
  });

  testWidgets('a late Goal takes a new date', (tester) async {
    final c = await phone(tester);
    final goal = (await addGoal(
      tester,
      c,
      'Laptop',
      target: egp(5000),
      date: '2026-11-15',
      moves: {'2026-10-01': 4200},
    )).goal;
    await open(tester, c);
    await push(tester, GoalScreen(goalId: goal.id));
    expect(says('EGP 800 left'), findsOneWidget);
    await tap(tester, find.byKey(const Key('pickNewDate')));
    await tester.tap(find.text('31').last);
    await tester.tap(find.text('OK'));
    await settle(tester);
    expect((await goals(tester, c)).single.goal.date, day('2026-12-31'));
    expect(
      says('Set on Dec 1: EGP 800 left, all of it this month.'),
      findsOneWidget,
    );
  });

  testWidgets('every Goal screen fits Arabic, right to left, at 1.3x', (
    tester,
  ) async {
    final c = await phone(tester);
    final goal = (await vietnam(tester, c, december: 500)).goal;
    final japan = (await addGoal(
      tester,
      c,
      'اليابان',
      target: usd(1500),
      date: '2027-08-31',
      inCib: false,
      moves: {'2026-12-05': 7395},
    )).goal;
    final late = (await addGoal(
      tester,
      c,
      'Laptop',
      target: egp(5000),
      date: '2026-11-15',
      moves: {'2026-10-01': 4200},
    )).goal;
    await open(tester, c, language: 'ar');
    void rtl() {
      expect(
        Directionality.of(tester.element(find.byType(Scaffold).last)),
        TextDirection.rtl,
      );
      expect(tester.takeException(), isNull);
    }

    Future<void> scrollThrough() async {
      for (var i = 0; i < 6; i++) {
        await tester.dragFrom(const Offset(8, 300), const Offset(0, -250));
        await tester.pumpAndSettle();
      }
      rtl();
    }

    await push(tester, const GoalsScreen());
    expect(says('ينقص EGP 1,500 هذا الشهر'), findsOneWidget);
    await scrollThrough();
    for (final id in [goal.id, japan.id, late.id]) {
      await push(tester, GoalScreen(goalId: id));
      await scrollThrough();
    }
    await push(tester, const GoalFormScreen());
    await scrollThrough();
    await push(tester, GoalFormScreen(goal: goal));
    await scrollThrough();
    await tap(tester, find.byKey(const Key('saveGoal')));
    expect(says('هذه الخطة تحتاج'), findsOneWidget);
    rtl();
    await tap(tester, find.byKey(const Key('fixDate')));
    await tap(tester, find.byKey(const Key('closeGoal')));
    await push(tester, GoalScreen(goalId: goal.id));
    await tap(tester, find.byKey(const Key('takeMoneyOut')));
    await type(tester, 'amount', '3000');
    expect(says('ينخفض Vietnam إلى EGP 9,500'), findsOneWidget);
    rtl();
  });
}
