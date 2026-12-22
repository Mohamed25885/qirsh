import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/local_notifications.dart';
import 'package:qirsh/core/widgets/account_sheet.dart';
import 'package:qirsh/core/widgets/pill_button.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/goals_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/account.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/reminders.dart';
import 'package:qirsh/features/entries/add_entry_screen.dart';
import 'package:qirsh/features/entries/entries_providers.dart';
import 'package:qirsh/features/goals/goal_form_screen.dart';
import 'package:qirsh/features/goals/goal_screen.dart';
import 'package:qirsh/features/goals/goal_widgets.dart';
import 'package:qirsh/features/goals/goals_providers.dart';
import 'package:qirsh/features/goals/goals_screen.dart';
import 'package:qirsh/features/reminders/reminders_providers.dart';
import 'package:qirsh/features/trips/trip_form_screen.dart';
import 'package:qirsh/features/trips/trips_providers.dart';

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
      overrides: [firstWeekdayProvider.overrideWithValue(DateTime.saturday)],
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
    String? date,
    GoalEvery? every,
    String? started,
    Money? affordable,
    bool inCib = true,
    Map<String, int> moves = const {},
  }) async => (await tester.runAsync(() async {
    final id = await c
        .read(goalsRepositoryProvider)
        .create(
          name: name,
          target: target,
          date: date == null ? null : day(date),
          every: every,
          started: started == null ? null : day(started),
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

  /// The boards' Rainy day: EGP 500 a week, one week missed, 300 so far.
  Future<GoalFacts> rainyDay(WidgetTester tester, ProviderContainer c) =>
      addGoal(
        tester,
        c,
        'Rainy day',
        target: egp(500),
        every: GoalEvery.week,
        started: '2026-11-28',
        inCib: false,
        moves: {'2026-11-28': 500, '2026-12-12': 500, '2026-12-20': 300},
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

  for (final (language, ltr) in [('en', true), ('ar', false)]) {
    testWidgets('a Weekly Goal checks each week on its own ($language)', (
      tester,
    ) async {
      final c = await phone(tester);
      final goal = await rainyDay(tester, c);
      await open(tester, c, language: language);
      await push(tester, const GoalsScreen());
      expect(
        says(ltr ? 'This week: EGP 300 of 500' : 'هذا الأسبوع: EGP 300 من 500'),
        findsOneWidget,
      );
      final short = says(
        ltr ? 'EGP 200 short this week' : 'ينقص EGP 200 هذا الأسبوع',
      );
      expect(short, findsOneWidget);
      expect(
        says(ltr ? 'EGP 1,300 saved in all' : 'المجموع EGP 1,300'),
        findsOneWidget,
      );
      await tap(tester, find.byKey(Key('goal.${goal.goal.id}')));

      expect(find.byType(GoalScreen), findsOneWidget);
      expect(
        says(ltr ? 'Weekly Goal · EGP 500 a week' : 'هدف أسبوعي · EGP 500'),
        findsOneWidget,
      );
      expect(short, findsOneWidget);
      // A missed week isn't added: 200 more, not 700.
      expect(says(ltr ? 'Put in EGP 200' : 'إضافة EGP 200'), findsOneWidget);
      for (final week
          in ltr
              ? ['Dec 19–25', 'Dec 12–18', 'Dec 5–11', 'Nov 28 – Dec 4']
              : ['19–25 ديسمبر', '12–18 ديسمبر', '5–11 ديسمبر']) {
        await tester.ensureVisible(says(week).last);
        expect(says(week), findsWidgets, reason: week);
      }
      final scheme = Theme.of(tester.element(find.byType(GoalScreen)))
          .colorScheme;
      final missed = says(ltr ? 'Missed' : 'فات');
      expect(missed, findsOneWidget);
      // Never amber: it is over, and nothing is asked for it.
      expect(colourOf(tester, missed), scheme.onSurfaceVariant);
      expect(says(ltr ? 'In progress' : 'جارٍ'), findsOneWidget);
      expect(
        says(ltr ? 'Each week starts fresh.' : 'كل أسبوع يبدأ من جديد.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('more taken out than put in says so, and Stop below zero says '
      'what to do', (tester) async {
    final c = await phone(tester);
    final goal = await addGoal(
      tester,
      c,
      'Rainy day',
      target: egp(500),
      every: GoalEvery.week,
      started: '2026-12-12',
      inCib: false,
      moves: {'2026-12-14': 1000, '2026-12-20': -100},
    );
    final below = await addGoal(
      tester,
      c,
      'Gym',
      target: egp(100),
      every: GoalEvery.month,
      started: '2026-12-01',
      moves: {'2026-12-14': -50},
    );
    await open(tester, c);
    await push(tester, const GoalsScreen());
    expect(says('EGP 100 taken out'), findsOneWidget);
    await tap(tester, find.byKey(Key('goal.${goal.goal.id}')));
    expect(says('taken out · EGP 900 saved in all'), findsOneWidget);
    expect(says('EGP 600 short this week'), findsOneWidget);
    expect(says('below zero'), findsNothing);

    await push(tester, GoalScreen(goalId: below.goal.id));
    await tap(tester, find.byKey(const Key('stopGoal')));
    expect(says('Bring Gym back to zero first'), findsOneWidget);
    await tap(tester, says('Put money in').last);
    expect(find.byType(AddEntryScreen), findsOneWidget);
  });

  testWidgets('weeks follow the SIM card\'s country, not the language', (
    tester,
  ) async {
    for (final (home, first) in [
      ('EG', DateTime.saturday),
      ('VN', DateTime.monday),
      // The tests speak "en_US".
      (null, DateTime.sunday),
    ]) {
      final c = makeContainer(location: FakeLocationSource()..home = home);
      c.listen(firstWeekdayProvider, (_, _) {});
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      expect(c.read(firstWeekdayProvider), first, reason: home);
    }
  });

  /// Vietnam with all its EGP 20,000.
  Future<GoalFacts> saved(WidgetTester tester, ProviderContainer c) =>
      vietnam(tester, c, december: 8000);

  Future<Goal> read(WidgetTester tester, ProviderContainer c, String id) async {
    await tester.pumpAndSettle();
    return c.read(goalsProvider).value!.firstWhere((f) => f.goal.id == id).goal;
  }

  for (final (language, use, note) in [
    ('en', 'Use EGP 20,000', 'Vietnam moves to Past Goals'),
    ('ar', 'استخدام EGP 20,000', 'الأهداف السابقة'),
  ]) {
    testWidgets('Use moves the whole balance and the Goal is a Past Goal '
        '($language)', (tester) async {
      final c = await phone(tester);
      final goal = (await saved(tester, c)).goal;
      await open(tester, c, language: language);
      await push(tester, const GoalsScreen());
      expect(find.byKey(const Key('pastGoals')), findsNothing);
      await tap(tester, find.byKey(Key('goal.${goal.id}')));
      expect(find.byKey(const Key('putMoneyIn')), findsNothing);
      await tap(tester, find.byKey(const Key('useGoal')));
      expect(says(note), findsOneWidget);
      expect(says(use), findsOneWidget);
      // The Account it is under is picked already.
      await tap(tester, find.byKey(const Key('moveAndDelete')));
      // Back on the list, where no Goal is left but the Past Goals are.
      expect(find.byType(GoalScreen), findsNothing);
      await tap(tester, find.byKey(const Key('pastGoals')));
      expect(find.byKey(Key('pastGoal.${goal.id}')), findsOneWidget);
      expect(says('CIB'), findsOneWidget);
      expect(says('20,000'), findsOneWidget);
      expect(says(language == 'ar' ? 'اكتمل' : 'Reached'), findsOneWidget);
      final entries = c.read(entryItemsProvider).value!;
      expect(entries.where((e) => e.type == EntryType.transfer), hasLength(4));
    });
  }

  testWidgets('Keep saving raises the target; the balance stays', (
    tester,
  ) async {
    final c = await phone(tester);
    final goal = (await saved(tester, c)).goal;
    await open(tester, c);
    await push(tester, GoalScreen(goalId: goal.id));
    await tap(tester, find.byKey(const Key('keepSaving')));
    bool enabled() =>
        tester
            .widget<PillButton>(find.byKey(const Key('saveKeepSaving')))
            .onPressed !=
        null;
    // The same target, or a lower one, isn't more to save.
    expect(enabled(), isFalse);
    await tester.enterText(find.byKey(const Key('newTarget')), '15000');
    await tester.pumpAndSettle();
    expect(enabled(), isFalse);
    await tester.enterText(find.byKey(const Key('newTarget')), '30000');
    await tester.pumpAndSettle();
    expect(says('Your EGP 20,000 stays.'), findsOneWidget);
    expect(says('a month'), findsOneWidget);
    await tap(tester, find.byKey(const Key('saveKeepSaving')));
    expect((await read(tester, c, goal.id)).target, egp(30000));
    expect(c.read(goalsProvider).value!.single.balance, egp(20000));
    expect(find.byKey(const Key('putMoneyIn')), findsOneWidget);
  });

  testWidgets('a Goal for a Trip not created yet offers its target as the Trip '
      'Budget, and the Trip gets it', (tester) async {
    final c = await phone(tester);
    final goal = (await saved(tester, c)).goal;
    await open(tester, c);
    await push(tester, GoalFormScreen(goal: goal));
    await tap(tester, find.byKey(const Key('goalTrip')));
    await tap(tester, find.byKey(const Key('pick:Not created yet')));
    await tap(tester, find.byKey(const Key('saveGoal')));
    expect((await read(tester, c, goal.id)).trip, (tripId: null));

    await push(tester, const TripFormScreen());
    expect(says('From your Vietnam Goal'), findsOneWidget);
    expect(says('EGP 20,000 of 20,000 · Reached'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('tripName')), 'Hanoi');
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(tester);
    await tap(tester, find.byKey(Key('useAsBudget.${goal.id}')));
    for (final key in ['tripStart', 'tripEnd']) {
      await tap(tester, find.byKey(Key(key)));
      await tap(tester, find.text('OK'));
    }
    await tap(tester, find.byKey(const Key('saveTrip')));
    final trip = c.read(tripsProvider).value!.single;
    expect(trip.budget, egp(20000));
    expect((await read(tester, c, goal.id)).trip, (tripId: trip.id));
    await push(tester, const TripFormScreen());
    expect(says('From your Vietnam Goal'), findsNothing);
  });

  testWidgets(
    'a Goal whose target is no longer the Trip Budget is not linked',
    (tester) async {
      final c = await phone(tester);
      final goal = (await saved(tester, c)).goal;
      await tester.runAsync(
        () => c.read(goalsRepositoryProvider).link(goal.id, (tripId: null)),
      );
      await open(tester, c);
      await push(tester, const TripFormScreen());
      await tester.enterText(find.byKey(const Key('tripName')), 'Hanoi');
      FocusManager.instance.primaryFocus?.unfocus();
      await settle(tester);
      await tap(tester, find.byKey(Key('useAsBudget.${goal.id}')));
      await type(tester, 'tripBudget', '9000');
      FocusManager.instance.primaryFocus?.unfocus();
      await settle(tester);
      for (final key in ['tripStart', 'tripEnd']) {
        await tap(tester, find.byKey(Key(key)));
        await tap(tester, find.text('OK'));
      }
      await tap(tester, find.byKey(const Key('saveTrip')));
      expect(c.read(tripsProvider).value!.single.budget, egp(9000));
      expect((await read(tester, c, goal.id)).trip, (tripId: null));
    },
  );

  testWidgets('Keep saving, a Trip from a Goal and the start of a Trip fit '
      'Arabic at 1.3x', (tester) async {
    final c = await phone(tester);
    final goal = (await saved(tester, c)).goal;
    await tester.runAsync(
      () => c.read(goalsRepositoryProvider).link(goal.id, (tripId: null)),
    );
    await open(tester, c, language: 'ar');
    void fits(String text) {
      expect(says(text), findsOneWidget);
      expect(Directionality.of(tester.element(says(text))), TextDirection.rtl);
      expect(tester.takeException(), isNull);
    }

    await push(tester, GoalScreen(goalId: goal.id));
    await tap(tester, find.byKey(const Key('keepSaving')));
    await tester.enterText(find.byKey(const Key('newTarget')), '30000');
    await tester.pumpAndSettle();
    fits('مواصلة الادخار لـ');
    Navigator.of(tester.element(find.byKey(const Key('newTarget')))).pop();
    await tester.pumpAndSettle();
    await push(tester, const TripFormScreen());
    fits('من هدف');
    Navigator.of(tester.element(find.byKey(const Key('tripName'))))
        .popUntil((r) => r.isFirst);
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => c
          .read(tripsRepositoryProvider)
          .save(
            name: 'هانوي',
            start: day('2026-12-22'),
            end: day('2026-12-30'),
            budget: egp(20000),
            currencies: const [],
            goalId: goal.id,
          ),
    );
    await settle(tester);
    fits('تبدأ اليوم');
  });

  for (final used in [true, false]) {
    testWidgets('the start of its Trip asks to use the Goal once: '
        '${used ? 'Use' : 'Not now'}', (tester) async {
      final c = await phone(tester);
      final goal = (await saved(tester, c)).goal;
      await tester.runAsync(
        () => c
            .read(tripsRepositoryProvider)
            .save(
              name: 'Hanoi',
              start: day('2026-12-22'),
              end: day('2026-12-30'),
              budget: egp(20000),
              currencies: const [],
              goalId: goal.id,
            ),
      );
      await open(tester, c);
      expect(says('Hanoi starts today'), findsOneWidget);
      expect(says('Your Vietnam Goal is ready'), findsOneWidget);
      await tap(
        tester,
        used ? find.byKey(const Key('moveAndDelete')) : find.text('Not now'),
      );
      expect(says('Hanoi starts today'), findsNothing);
      if (used) {
        expect(c.read(goalsProvider).value, isEmpty);
      } else {
        expect((await read(tester, c, goal.id)).askedTripId, isNotNull);
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      await open(tester, c);
      expect(says('Hanoi starts today'), findsNothing);
    });
  }

  for (final (language, lines) in [
    (
      'en',
      [
        'EGP 14,000 of 20,000 saved',
        'Vietnam is 70% there',
        '≈ EGP 14,000 to go for Vietnam',
        'More than halfway',
        'EGP 14,000 went into Vietnam this month',
        'Put EGP 14,000 toward Vietnam',
      ],
    ),
    (
      'ar',
      [
        'ادّخرت EGP 14,000 من 20,000',
        'Vietnam: وصلت إلى 70%',
        'متبقٍ ≈ EGP 14,000 لـVietnam',
        'تجاوزت المنتصف',
        'دخل EGP 14,000 في Vietnam هذا الشهر',
        'ضع EGP 14,000 لـVietnam',
      ],
    ),
  ]) {
    testWidgets('the notification lines ($language)', (tester) async {
      await open(tester, await phone(tester), language: language);
      final said = [
        for (final kind in GoalLineKind.values)
          goalLineText((
            goalId: 'g',
            kind: kind,
            amount: egp(14000),
            about: kind == GoalLineKind.left,
            target: egp(20000),
            percent: 70,
          ), 'Vietnam').replaceAll(RegExp('[\u2066-\u2069]'), ''),
      ];
      expect(said, lines);
    });
  }

  testWidgets('a Goal has its own switch, and its notification opens it', (
    tester,
  ) async {
    final c = await phone(tester);
    final dated = (await vietnam(tester, c)).goal;
    final weekly = (await rainyDay(tester, c)).goal;
    await open(tester, c);
    (c.read(reminderSchedulerProvider) as FakeReminderScheduler).tapGoal!(
      weekly.id,
    );
    await settle(tester);
    expect(find.byType(GoalScreen), findsOneWidget);
    expect(says('Remind me each week'), findsOneWidget);
    expect(says('On Saturday'), findsOneWidget);
    await tap(tester, find.byKey(const Key('goalNotes')));
    expect((await read(tester, c, weekly.id)).notes, isFalse);
    await push(tester, GoalScreen(goalId: dated.id));
    expect(says('At most one a week, in the daytime'), findsOneWidget);
    await tap(tester, find.byKey(const Key('goalNotes')));
    await tap(tester, find.byKey(const Key('goalNotes')));
    expect((await read(tester, c, dated.id)).notes, isTrue);
  });

  testWidgets('New Goal says what it will remind of, and can turn it off', (
    tester,
  ) async {
    final c = await phone(tester);
    await open(tester, c, language: 'ar');
    await push(tester, const GoalFormScreen());
    expect(says('ملاحظة تقدّم أسبوعية'), findsOneWidget);
    await tap(tester, find.text('أسبوعي'));
    await type(tester, 'goalName', 'السيارة');
    await type(tester, 'goalTarget', '500');
    expect(says('يوم السبت: «ضع EGP 500 لـالسيارة»'), findsOneWidget);
    await tap(tester, find.text('شهري'));
    expect(says('يوم 1: «ضع EGP 500 لـالسيارة»'), findsOneWidget);
    await tap(tester, find.byKey(const Key('goalNotes')));
    expect(tester.takeException(), isNull);
    await tap(tester, find.byKey(const Key('saveGoal')));
    expect((await goals(tester, c)).single.goal.notes, isFalse);
  });

  testWidgets('a Monthly Goal is on track once its amount arrived', (
    tester,
  ) async {
    final c = await phone(tester);
    final goal = await addGoal(
      tester,
      c,
      'House',
      target: egp(3000),
      every: GoalEvery.month,
      started: '2026-11-02',
      moves: {'2026-11-05': 3000, '2026-12-05': 3000},
    );
    await open(tester, c);
    await push(tester, GoalScreen(goalId: goal.goal.id));
    expect(says('Monthly Goal · in CIB'), findsOneWidget);
    expect(says('of EGP 3,000 · EGP 6,000 saved in all'), findsOneWidget);
    expect(says("This month's amount has arrived"), findsOneWidget);
    expect(says('Put money in'), findsOneWidget);
    expect(says('November'), findsOneWidget);
    expect(says('October'), findsNothing);
  });

  testWidgets('a new Goal can be weekly: no date, and it says its week', (
    tester,
  ) async {
    final c = await phone(tester);
    await open(tester, c);
    await push(tester, const GoalFormScreen());
    expect(find.byKey(const Key('goalDate')), findsOneWidget);
    await tap(tester, find.text('Weekly'));
    expect(find.byKey(const Key('goalDate')), findsNothing);
    expect(find.byKey(const Key('goalAffordable')), findsNothing);
    expect(says('EVERY WEEK'), findsOneWidget);
    expect(says('Weeks run Saturday to Friday.'), findsOneWidget);
    await type(tester, 'goalName', 'Rainy day');
    await type(tester, 'goalTarget', '500');
    await tap(tester, find.byKey(const Key('saveGoal')));
    final goal = (await goals(tester, c)).single.goal;
    expect((goal.name, goal.target), ('Rainy day', egp(500)));
    expect((goal.every, goal.date), (GoalEvery.week, null));
    expect(goal.started, day('2026-12-22'));

    // Its kind can't be changed later; the amount can.
    await push(tester, GoalFormScreen(goal: goal));
    expect(find.text('Monthly'), findsNothing);
    await type(tester, 'goalTarget', '700');
    await tap(tester, find.byKey(const Key('saveGoal')));
    expect((await goals(tester, c)).single.goal.target, egp(700));
  });

  testWidgets('a Transfer says what it does to this week', (tester) async {
    final c = await phone(tester);
    final goal = await rainyDay(tester, c);
    await open(tester, c);
    await push(tester, GoalScreen(goalId: goal.goal.id));
    await tap(tester, find.byKey(const Key('putMoneyIn')));
    await tester.scrollUntilVisible(
      find.byType(GoalMoveNote),
      150,
      scrollable: find.byType(Scrollable).last,
    );
    expect(
      says('Rainy day will be on track: EGP 500 of 500 this week.'),
      findsOneWidget,
    );
  });

  testWidgets('stopping one moves its whole balance where the user says', (
    tester,
  ) async {
    final c = await phone(tester);
    final goal = await rainyDay(tester, c);
    await open(tester, c);
    await push(tester, GoalScreen(goalId: goal.goal.id));
    await tap(tester, find.byKey(const Key('stopGoal')));
    expect(says('Stop Rainy day?'), findsOneWidget);
    expect(says('Money that leaves your Accounts'), findsOneWidget);
    expect(find.byKey(const Key('walletFee')), findsNothing);
    await tap(tester, find.byKey(Key('walletDest.$cib')));
    expect(says('Stop and use EGP 1,300'), findsOneWidget);
    await tap(tester, find.byKey(const Key('moveAndDelete')));
    expect(find.byType(GoalScreen), findsNothing);
    expect(await goals(tester, c), isEmpty);
    final banks = (await tester.runAsync(
      () => latest(c, balancesProvider.future),
    ))!;
    expect(banks.firstWhere((b) => b.account.id == cib).balance, egp(50000));
  });

  testWidgets('its money can leave for External, and an empty one just asks', (
    tester,
  ) async {
    final c = await phone(tester);
    final goal = await rainyDay(tester, c);
    await open(tester, c);
    await push(tester, GoalScreen(goalId: goal.goal.id));
    await tap(tester, find.byKey(const Key('stopGoal')));
    await tap(tester, find.byKey(const Key('walletDest.external')));
    await tap(tester, find.byKey(const Key('moveAndDelete')));
    expect(await goals(tester, c), isEmpty);
    final banks = (await tester.runAsync(
      () => latest(c, balancesProvider.future),
    ))!;
    expect(banks.firstWhere((b) => b.account.id == cib).balance, egp(48700));

    final empty = await addGoal(
      tester,
      c,
      'Gym',
      target: egp(100),
      every: GoalEvery.month,
      started: '2026-12-22',
    );
    await push(tester, GoalScreen(goalId: empty.goal.id));
    await tap(tester, find.byKey(const Key('stopGoal')));
    expect(says('It holds no money.'), findsOneWidget);
    await tap(tester, find.text('Stop'));
    expect(await goals(tester, c), isEmpty);
  });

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
    expect(accounts.firstWhere((b) => b.account.id == cib).balance, egp(50000));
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
