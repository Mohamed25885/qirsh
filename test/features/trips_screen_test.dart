import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/device_preferences.dart';
import 'package:qirsh/core/widgets/money_text.dart';
import 'package:qirsh/core/widgets/widgets.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/data/tables.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry_item.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/trip.dart';
import 'package:qirsh/features/entries/entries_providers.dart';
import 'package:qirsh/features/trips/trip_form_screen.dart';
import 'package:qirsh/features/trips/trip_screen.dart';
import 'package:qirsh/features/trips/trips_providers.dart';
import 'package:qirsh/features/trips/trips_screen.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

/// The New Trip form, the Trip's screen, and Trips on Home and the Entry
/// forms (#12, ADR 0045).
void main() {
  CalendarDay dec(int day) => CalendarDay(2026, 12, day);
  final wallet = AccountsRepository.cashWalletId('EGP');

  Future<ProviderContainer> start(
    WidgetTester tester, {
    Future<void> Function(ProviderContainer c)? seed,
    bool small = false,
  }) async {
    final c = makeContainer(
      clock: FakeClock()..now = DateTime(2026, 12, 13, 12),
      rates: FakeRateSource()
        ..rates['USD>EGP'] = '50'
        ..rates['EGP>USD'] = '0.02',
    );
    await tester.runAsync(() async {
      await c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP');
      await seed?.call(c);
    });
    if (small) {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }
    await pumpQirsh(
      tester,
      c,
      textScale: small ? 1.3 : 1,
      phoneStorage: {'locale': small ? 'ar' : 'en'},
    );
    return c;
  }

  Future<String> spend(ProviderContainer c, String title, int pounds, int on) =>
      c
          .read(entriesRepositoryProvider)
          .logExpense(
            title: title,
            accountId: wallet,
            amount: Money(pounds * 100, 'EGP'),
            categoryId: stableId('category/food'),
            paidDate: dec(on),
          );

  Future<String> trip(
    ProviderContainer c,
    int from,
    int to, {
    String name = 'Vietnam',
    Set<String> add = const {},
  }) => c
      .read(tripsRepositoryProvider)
      .save(
        name: name,
        start: dec(from),
        end: dec(to),
        budget: Money(150000, 'USD'),
        currencies: const ['VND', 'USD'],
        add: add,
      );

  Future<void> open(WidgetTester tester, Widget screen) async {
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(MaterialPageRoute<void>(builder: (_) => screen));
    await settle(tester);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(tester);
    await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await settle(tester);
  }

  Future<void> pick(WidgetTester tester, String field, String day) async {
    await tap(tester, find.byKey(Key(field)));
    await tester.tap(find.text(day).last);
    await tester.tap(find.text('OK'));
    await settle(tester);
  }

  Future<List<EntryItem>> entries(WidgetTester tester, ProviderContainer c) =>
      tester
          .runAsync(() => latest(c, entryItemsProvider.future))
          .then((v) => v!);
  Future<List<Trip>> trips(WidgetTester tester, ProviderContainer c) =>
      tester.runAsync(() => latest(c, tripsProvider.future)).then((v) => v!);

  bool canSave(WidgetTester tester) => tester
      .widget<ButtonStyleButton>(
        find.descendant(
          of: find.byKey(const Key('saveTrip')),
          matching: find.bySubtype<ButtonStyleButton>(),
        ),
      )
      .enabled;

  testWidgets('New Trip saves what was typed and ticked', (tester) async {
    late String flights;
    final c = await start(
      tester,
      seed: (c) async {
        flights = await spend(c, 'Flights', 21000, 1);
        await spend(c, 'Lunch', 100, 2);
      },
    );
    await tester.tap(find.byKey(const Key('quickEntryAdd')));
    await settle(tester);
    await tap(tester, find.byKey(const Key('addMenu.trip')));
    await settle(tester);
    expect(canSave(tester), isFalse);

    await tester.enterText(find.byKey(const Key('tripName')), 'Vietnam');
    await pick(tester, 'tripStart', '16');
    await pick(tester, 'tripEnd', '20');
    expect(find.text('5 days'), findsOneWidget);
    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('tripBudget')),
        matching: find.byType(TextFormField),
      ),
      '74000',
    );
    await settle(tester);
    expect(canSave(tester), isTrue);
    await tap(tester, find.byKey(const Key('tripUses.EGP')));
    await tap(tester, find.byKey(Key('preTrip.$flights')));
    await tester.tap(find.byKey(const Key('saveTrip')));
    await settle(tester);

    final saved = (await trips(tester, c)).single;
    expect(saved.name, 'Vietnam');
    expect((saved.start, saved.end), (dec(16), dec(20)));
    expect(saved.budget, Money(7400000, 'EGP'));
    expect(saved.currencies, ['EGP']);
    expect(
      [
        for (final e in await entries(tester, c))
          if (e.tripId == saved.id) e.title,
      ],
      ['Flights'],
    );
    // Home says when it starts.
    expect(find.textContaining('starts in 3 days'), findsOneWidget);
    expect(find.textContaining('1 Pre-trip Expense'), findsOneWidget);
  });

  testWidgets('days that overlap another Trip can\'t be saved', (tester) async {
    await start(tester, seed: (c) => trip(c, 16, 20));
    await open(tester, const TripFormScreen());
    await tester.enterText(find.byKey(const Key('tripName')), 'Cairo');
    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('tripBudget')),
        matching: find.byType(TextFormField),
      ),
      '100',
    );
    await pick(tester, 'tripStart', '20');
    await pick(tester, 'tripEnd', '22');
    expect(find.byKey(const Key('tripOverlap')), findsOneWidget);
    expect(canSave(tester), isFalse);
    // Moving the start keeps the length.
    await pick(tester, 'tripStart', '21');
    expect(find.byKey(const Key('tripOverlap')), findsNothing);
    expect(find.text('3 days'), findsOneWidget);
    expect(canSave(tester), isTrue);
  });

  Finder total() => find.descendant(
    of: find.byKey(const Key('tripBudget')),
    matching: find.byType(TextFormField),
  );

  testWidgets('a pre-trip row leaves no empty space before its checkbox', (
    tester,
  ) async {
    await start(tester, seed: (c) => spend(c, 'Supermarket', 1240, 3));
    await open(tester, const TripFormScreen());
    await tester.scrollUntilVisible(
      find.text('Supermarket'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    final amount = find.descendant(
      of: find.byType(EntryRow),
      matching: find.byType(MoneyText),
    );
    expect(
      tester.getRect(find.byType(Checkbox)).left -
          tester.getRect(amount.first).right,
      lessThan(1),
    );
  });

  testWidgets('a Trip with no end date needs a Daily Budget only (#130)', (
    tester,
  ) async {
    final c = await start(tester);
    await open(tester, const TripFormScreen());
    await tester.enterText(find.byKey(const Key('tripName')), 'Cairo');
    await pick(tester, 'tripStart', '13');
    expect(find.text('No end date'), findsOneWidget);
    await tester.enterText(total(), '1000');
    await settle(tester);
    expect(canSave(tester), isFalse);
    await tester.enterText(find.byKey(const Key('tripDaily')), '40');
    await tester.enterText(total(), '');
    await settle(tester);
    expect(canSave(tester), isTrue);
    await tester.tap(find.byKey(const Key('saveTrip')));
    await settle(tester);

    final saved = (await trips(tester, c)).single;
    expect((saved.end, saved.budget), (null, null));
    expect(saved.dailyBudget, Money(4000, 'EGP'));

    // The next Trip has nowhere to go until this one has an end.
    await open(tester, const TripFormScreen());
    await tester.enterText(find.byKey(const Key('tripName')), 'Aswan');
    await tester.enterText(find.byKey(const Key('tripDaily')), '10');
    await pick(tester, 'tripStart', '20');
    expect(find.textContaining('has no end date'), findsOneWidget);
    expect(canSave(tester), isFalse);
  });

  testWidgets('before an open Trip, it is the new one that needs an end '
      '(#130)', (tester) async {
    await start(
      tester,
      seed: (c) => c
          .read(tripsRepositoryProvider)
          .save(
            name: 'Athens',
            start: dec(24),
            dailyBudget: Money(4000, 'EUR'),
            currencies: const [],
          ),
    );
    await open(tester, const TripFormScreen());
    await tester.enterText(find.byKey(const Key('tripName')), 'Cairo');
    await tester.enterText(find.byKey(const Key('tripDaily')), '40');
    await pick(tester, 'tripStart', '13');
    expect(
      tester.widget<Text>(find.byKey(const Key('tripOverlap'))).data,
      allOf(contains('Athens'), contains('Give this Trip an end date')),
    );
    expect(canSave(tester), isFalse);
    await pick(tester, 'tripEnd', '15');
    expect(find.byKey(const Key('tripOverlap')), findsNothing);
    expect(canSave(tester), isTrue);
  });

  testWidgets('the form says when the Daily Budget adds up to more than the '
      'Trip Budget, and an end date can be taken off (#130)', (tester) async {
    final c = await start(tester, seed: (c) => trip(c, 16, 20));
    final saved = (await trips(tester, c)).single;
    await open(tester, TripFormScreen(trip: saved));
    final daily = find.byKey(const Key('tripDaily'));
    await tester.enterText(daily, '300');
    await settle(tester);
    expect(find.byKey(const Key('dailyTooMuch')), findsNothing);
    await tester.enterText(daily, '301');
    await settle(tester);
    expect(
      tester.widget<Text>(find.byKey(const Key('dailyTooMuch'))).data,
      allOf(contains('Over 5 days'), contains('USD 1,505')),
    );
    // It is said, not refused.
    expect(canSave(tester), isTrue);
    await tap(tester, find.byKey(const Key('clearTripEnd')));
    expect(find.byKey(const Key('dailyTooMuch')), findsNothing);
    await tester.tap(find.byKey(const Key('saveTrip')));
    await settle(tester);
    final edited = (await trips(tester, c)).single;
    expect(edited.end, isNull);
    expect(edited.budget, Money(150000, 'USD'));
    expect(edited.dailyBudget, Money(30100, 'USD'));
  });

  testWidgets('an ended Trip with only a Daily Budget is held to it (#130)', (
    tester,
  ) async {
    late String id;
    await start(
      tester,
      seed: (c) async {
        final trips = c.read(tripsRepositoryProvider);
        id = await trips.save(
          name: 'Cairo',
          start: dec(10),
          dailyBudget: Money(10000, 'EGP'),
          currencies: const [],
        );
        await spend(c, 'Museum', 150, 11);
        await trips.end(id, day: dec(12));
      },
    );
    await open(tester, TripScreen(tripId: id));
    expect(find.text('3 days · Past Trip'), findsOneWidget);
    expect(
      find.textContaining('150\u2069 saved · under budget'),
      findsOneWidget,
    );
    expect(find.textContaining('Trip Budget'), findsNothing);
    expect(find.byKey(const Key('resumeTrip')), findsOneWidget);
  });

  testWidgets('the days can be picked in any order, and a tick survives a '
      'new start', (tester) async {
    late String flight;
    final c = await start(
      tester,
      seed: (c) async => flight = await spend(c, 'Flight', 500, 10),
    );
    await open(tester, const TripFormScreen());
    await tester.enterText(find.byKey(const Key('tripName')), 'Cairo');
    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('tripBudget')),
        matching: find.byType(TextFormField),
      ),
      '100',
    );
    await pick(tester, 'tripEnd', '15');
    await tap(tester, find.byKey(Key('preTrip.$flight')));
    await pick(tester, 'tripStart', '20');
    expect(tester.takeException(), isNull);
    expect(find.text('1 day'), findsOneWidget);
    await pick(tester, 'tripStart', '8');
    await tester.tap(find.byKey(const Key('saveTrip')));
    await settle(tester);
    expect((await trips(tester, c)).single.start, dec(8));
    expect((await entries(tester, c)).single.tripId, isNotNull);
  });

  testWidgets('editing a Trip keeps its Pre-trip Expenses, and the bin '
      'deletes it', (tester) async {
    final c = await start(
      tester,
      seed: (c) async =>
          trip(c, 16, 20, add: {await spend(c, 'Flights', 5000, 1)}),
    );
    final saved = (await trips(tester, c)).single;
    await open(tester, TripFormScreen(trip: saved));
    await tester.enterText(find.byKey(const Key('tripName')), 'Hanoi');
    await settle(tester);
    await tester.tap(find.byKey(const Key('saveTrip')));
    await settle(tester);
    expect((await trips(tester, c)).single.name, 'Hanoi');
    expect((await entries(tester, c)).single.tripId, saved.id);

    await open(tester, TripFormScreen(trip: saved));
    await tester.tap(find.byKey(const Key('deleteTrip')));
    await settle(tester);
    await tester.tap(find.text('Delete').last);
    await settle(tester);
    expect(await trips(tester, c), isEmpty);
    expect((await entries(tester, c)).single.tripId, isNull);
  });

  testWidgets('a Trip shows its total in both currencies and its parts', (
    tester,
  ) async {
    late String id;
    await start(
      tester,
      seed: (c) async {
        id = await trip(c, 10, 20, add: {await spend(c, 'Flights', 5000, 1)});
        await spend(c, 'Pho', 100, 12);
        await c
            .read(entriesRepositoryProvider)
            .update(await spend(c, 'Cruise', 1000, 12), oneOff: true);
      },
    );
    expect(find.textContaining('Day 4'), findsOneWidget);
    await tester.tap(find.byKey(const Key('tripMenu')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('tripOverview')));
    await settle(tester);
    expect(find.byType(TripScreen), findsOneWidget);
    Finder part(String name, String amount) => find.descendant(
      of: find.byKey(Key('part.$name')),
      matching: find.textContaining(amount, findRichText: true),
    );
    expect(part('preTrip', '100'), findsWidgets);
    expect(part('oneOff', '20'), findsWidgets);
    expect(part('daily', '2'), findsWidgets);
    expect(
      tester.widget<Text>(find.byKey(const Key('tripTotalHome'))).data,
      contains('EGP 6,100'),
    );
    await open(tester, const TripsScreen());
    expect(find.byKey(Key('trip.$id')), findsOneWidget);
  });

  testWidgets('Add Expense joins today\'s Trip, and can be a One-off or off '
      'it', (tester) async {
    final c = await start(tester, seed: (c) => trip(c, 10, 20));
    Future<void> add(String title, Future<void> Function() change) async {
      await openAddExpense(tester);
      await tester.enterText(find.byKey(const Key('amount')), '50');
      await tester.enterText(find.byKey(const Key('title')), title);
      await change();
      await tester.tap(find.textContaining('Save').last);
      await settle(tester);
    }

    await add('Cruise', () => tap(tester, find.byKey(const Key('oneOff'))));
    await add('Netflix', () async {
      await tap(tester, find.byKey(const Key('entryTrip')));
      await tester.tap(find.text('No Trip').last);
      await settle(tester);
      expect(find.byKey(const Key('oneOff')), findsNothing);
    });
    final all = {for (final e in await entries(tester, c)) e.title: e};
    expect(all['Cruise']!.oneOff, isTrue);
    expect(all['Cruise']!.tripId, isNotNull);
    expect(all['Netflix']!.tripId, isNull);
  });

  testWidgets('a long-press moves an Entry to a Trip, and Entries filters by '
      'it', (tester) async {
    final c = await start(
      tester,
      seed: (c) async {
        await trip(c, 16, 20);
        await spend(c, 'Visa', 900, 3);
        await spend(c, 'Lunch', 90, 4);
      },
    );
    await tester.tap(find.byTooltip('Entries'));
    await settle(tester);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -200));
    await settle(tester);
    await tester.longPress(find.text('Visa'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('action:moveToTrip')));
    await settle(tester);
    await tester.tap(find.text('Vietnam').last);
    await settle(tester);
    final all = await entries(tester, c);
    expect(all.firstWhere((e) => e.title == 'Visa').tripId, isNotNull);
    expect(all.firstWhere((e) => e.title == 'Lunch').tripId, isNull);

    final trips = c.read(tripsProvider).value!;
    c
        .read(entriesQueryProvider.notifier)
        .setFilter(EntryFilter(tripId: trips.single.id));
    await settle(tester);
    expect(find.text('Visa'), findsOneWidget);
    expect(find.text('Lunch'), findsNothing);
  });

  testWidgets('the upcoming Trip leaves Home when its switch in Settings is '
      'off, and stays under Trips (#131)', (tester) async {
    final c = await start(tester, seed: (c) => trip(c, 16, 20));
    expect(find.byKey(const Key('homeTrip')), findsOneWidget);
    await tester.tap(find.byKey(const Key('openSettings')));
    await settle(tester);
    final row = find.byKey(const Key('settingsUpcomingTrip'));
    await tester.scrollUntilVisible(row, 150);
    await tester.ensureVisible(row);
    await settle(tester);
    await tester.tap(row);
    await settle(tester);
    await tester.pageBack();
    await settle(tester);
    expect(find.byKey(const Key('homeTrip')), findsNothing);
    // A new start reads it back from the phone.
    c.invalidate(upcomingTripCardProvider);
    await settle(tester);
    expect(find.byKey(const Key('homeTrip')), findsNothing);
    await open(tester, const TripsScreen());
    expect(find.text('Vietnam'), findsOneWidget);
  });

  testWidgets('Arabic counts days with its own forms', (tester) async {
    await start(tester, small: true, seed: (c) => trip(c, 16, 30));
    expect(find.textContaining('بعد 3 أيام'), findsOneWidget);
    await tester.tap(find.byKey(const Key('homeTrip')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('editTrip')));
    await settle(tester);
    expect(find.text('15 يومًا'), findsOneWidget);
  });

  testWidgets('Trip screens fit a small phone in Arabic at 1.3', (
    tester,
  ) async {
    late String id;
    final c = await start(
      tester,
      small: true,
      seed: (c) async {
        id = await trip(
          c,
          10,
          20,
          add: {await spend(c, 'طيران القاهرة هانوي ذهاب وعودة', 2075000, 1)},
        );
        await c
            .read(entriesRepositoryProvider)
            .update(await spend(c, 'رحلة بحرية', 1000, 12), oneOff: true);
        await trip(c, 24, 28, name: 'رحلة عائلية طويلة إلى أسوان والأقصر');
        await c
            .read(tripsRepositoryProvider)
            .save(
              name: 'رحلة بلا نهاية محددة إلى الواحات',
              start: dec(29),
              dailyBudget: Money(123456789, 'EGP'),
              currencies: const [],
            );
      },
    );
    final all = await trips(tester, c);
    for (final screen in [
      TripScreen(tripId: id),
      TripFormScreen(trip: all.first),
      TripScreen(tripId: all.last.id),
      TripFormScreen(trip: all.last),
      const TripFormScreen(),
      const TripsScreen(),
    ]) {
      await open(tester, screen);
      expect(tester.takeException(), isNull, reason: '$screen');
      await tester.drag(
        find.byType(Scrollable).last,
        const Offset(0, -2000),
        warnIfMissed: false,
      );
      await settle(tester);
      expect(tester.takeException(), isNull, reason: '$screen scrolled');
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await settle(tester);
    }
  });
}
