import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/device_preferences.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/data/tables.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry.dart';
import 'package:qirsh/domain/entry_item.dart';
import 'package:qirsh/domain/local_time.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/trip.dart';
import 'package:qirsh/features/home/home_screen.dart';
import 'package:qirsh/features/trips/end_trip_screen.dart';
import 'package:qirsh/features/trips/trip_mode_screen.dart';
import 'package:qirsh/features/trips/trip_screen.dart';
import 'package:qirsh/features/trips/trips_providers.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

/// Ending a Trip, and what a Past Trip shows (#14, ADR 0047). The Trip is
/// 10 to 20 Dec, USD 1,100; the wallet holds VND 1,000,000, USD 40.
void main() {
  CalendarDay dec(int day) => CalendarDay(2026, 12, day);
  final home = AccountsRepository.cashWalletId('EGP');

  Future<(ProviderContainer, String dong, String id)> start(
    WidgetTester tester, {
    int today = 18,
    bool small = false,
    bool rates = true,
    Future<void> Function(ProviderContainer c, String dong)? seed,
  }) async {
    final source = FakeRateSource();
    if (rates) {
      source
        ..rates['USD>EGP'] = '50'
        ..rates['EGP>USD'] = '0.02'
        ..rates['VND>EGP'] = '0.002'
        ..rates['VND>USD'] = '0.00004';
    }
    final c = makeContainer(
      clock: FakeClock()..now = DateTime(2026, 12, today, 12),
      rates: source,
    );
    late String dong, id;
    await tester.runAsync(() async {
      await c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP');
      final accounts = c.read(accountsRepositoryProvider);
      dong = await accounts.createCashWallet(
        currency: 'VND',
        openingBalance: Money(1000000, 'VND'),
      );
      id = await c
          .read(tripsRepositoryProvider)
          .save(
            name: small ? 'رحلة عائلية طويلة إلى فيتنام' : 'Vietnam',
            start: dec(10),
            end: dec(20),
            budget: Money(110000, 'USD'),
            currencies: const ['VND'],
          );
      await seed?.call(c, dong);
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
    return (c, dong, id);
  }

  Future<void> tap(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)));
    await settle(tester);
    await tester.tap(find.byKey(Key(key)));
    await settle(tester);
  }

  Future<void> open(WidgetTester tester, Widget screen) async {
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(MaterialPageRoute<void>(builder: (_) => screen));
    await settle(tester);
  }

  Future<void> openFromMenu(WidgetTester tester) async {
    await tap(tester, 'tripMenu');
    await tap(tester, 'endTripNow');
  }

  Future<List<EntryItem>> entries(WidgetTester tester, ProviderContainer c) =>
      tester
          .runAsync(
            () => c.read(entriesRepositoryProvider).watchEntries().first,
          )
          .then((e) => e!);
  Future<Trip> trip(WidgetTester tester, ProviderContainer c) => tester
      .runAsync(() => c.read(tripsRepositoryProvider).watchAll().first)
      .then((t) => t!.single);
  Future<Money> balance(WidgetTester tester, ProviderContainer c, String id) =>
      tester
          .runAsync(() => c.read(accountsRepositoryProvider).balanceOf(id))
          .then((b) => b!);

  String plain(WidgetTester tester, Finder f) =>
      tester.widget<Text>(f).data!.replaceAll(RegExp('[\u2066-\u2069]'), '');

  testWidgets('Write-off is preselected and says what it is worth', (
    tester,
  ) async {
    final (c, dong, id) = await start(tester);
    await openFromMenu(tester);
    expect(find.text('Day 9 of 11 · ends early'), findsOneWidget);
    expect(
      plain(tester, find.textContaining('One-off Expense of')),
      'Records a One-off Expense of USD 40 that empties the wallet. It counts '
      'in the Trip total.',
    );
    await tap(tester, 'endTrip');
    expect(find.byType(EndTripScreen), findsNothing);
    expect(find.byType(TripModeScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    final e = (await entries(tester, c)).single;
    expect((e.title, e.oneOff, e.tripId), ('Write-off', true, id));
    expect(e.paid, Money(1000000, 'VND'));
    // Done at home as often as not: it says nothing about where the Trip was.
    expect(e.localTime, isNull);
    expect((await balance(tester, c, dong)).minorUnits, 0);
    expect((await trip(tester, c)).endedOn, dec(18));
  });

  testWidgets('Convert asks what you got, and only then can the Trip end', (
    tester,
  ) async {
    final (c, dong, _) = await start(tester);
    await openFromMenu(tester);
    await tap(tester, 'convert.$dong');
    await tap(tester, 'endTrip');
    expect(find.byType(EndTripScreen), findsOneWidget);
    await tester.enterText(find.byKey(Key('got.$dong')), '1900');
    await settle(tester);
    await tap(tester, 'endTrip');
    final e = (await entries(tester, c)).single;
    expect(e.type, EntryType.exchange);
    expect(await balance(tester, c, home), Money(190000, 'EGP'));
    expect((await balance(tester, c, dong)).minorUnits, 0);
  });

  testWidgets('Keep leaves the wallet, and Home stops asking', (tester) async {
    final (c, dong, _) = await start(tester, today: 22);
    // The upcoming Trip's switch doesn't touch this card (#131).
    await c.read(upcomingTripCardProvider.notifier).set(false);
    await settle(tester);
    expect(
      find.text('Cash is left. Choose what happens to it.'),
      findsOneWidget,
    );
    await tap(tester, 'homeTrip');
    await tap(tester, 'keep.$dong');
    await tap(tester, 'endTrip');
    expect(await entries(tester, c), isEmpty);
    expect(await balance(tester, c, dong), Money(1000000, 'VND'));
    expect(find.byKey(const Key('homeTrip')), findsNothing);
  });

  testWidgets('with no rate to hand, one can be typed for the Write-off', (
    tester,
  ) async {
    final (c, dong, _) = await start(tester, rates: false);
    await openFromMenu(tester);
    await tap(tester, 'endTrip');
    expect(find.byType(EndTripScreen), findsOneWidget);
    expect(await entries(tester, c), isEmpty);
    await tester.ensureVisible(find.byKey(Key('writeOffRate.$dong')));
    await settle(tester);
    await tester.tap(find.text('Type a rate'));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('rateField')), '0.002');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle(tester);
    await tap(tester, 'endTrip');
    expect((await entries(tester, c)).single.oneOff, isTrue);
  });

  /// A second wallet, USD 40, on the same Trip.
  Future<String> dollars(ProviderContainer c, String _) => c
      .read(accountsRepositoryProvider)
      .createCashWallet(currency: 'USD', openingBalance: Money(4000, 'USD'))
      .then((usd) async {
        final trip = (await c.read(tripsRepositoryProvider).watchAll().first)
            .single;
        await c
            .read(tripsRepositoryProvider)
            .save(
              id: trip.id,
              name: trip.name,
              start: trip.start,
              end: trip.end,
              budget: trip.budget,
              currencies: const ['VND', 'USD'],
            );
        return usd;
      });

  testWidgets('only a kept wallet can be converted into', (tester) async {
    late String usd;
    final (_, dong, _) = await start(
      tester,
      seed: (c, dong) async => usd = await dollars(c, dong),
    );
    // Tall enough for both wallets.
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await openFromMenu(tester);
    await tap(tester, 'convert.$dong');
    await tap(tester, 'convertTo.$dong');
    expect(find.byKey(Key('account.$usd')), findsNothing);
    await tester.tapAt(const Offset(10, 10));
    await settle(tester);
    await tap(tester, 'keep.$usd');
    await tap(tester, 'convertTo.$dong');
    await tap(tester, 'account.$usd');
    await tester.enterText(find.byKey(Key('got.$dong')), '25');
    await settle(tester);
    // Emptied after all: the amount was in dollars, so it is asked again.
    await tap(tester, 'writeOff.$usd');
    expect(
      tester.widget<TextField>(find.byKey(Key('got.$dong'))).controller!.text,
      isEmpty,
    );
  });

  testWidgets('a deleted Other leaves the Write-off a Category that is there', (
    tester,
  ) async {
    final (c, _, _) = await start(
      tester,
      seed: (c, _) => c
          .read(categoriesRepositoryProvider)
          .delete(
            stableId('category/other'),
            moveTo: stableId('category/food'),
          ),
    );
    await openFromMenu(tester);
    await tap(tester, 'endTrip');
    final e = (await entries(tester, c)).single;
    expect(e.categoryId, isNot(stableId('category/other')));
  });

  testWidgets('cash belongs to the last Trip using it, and Home asks for any '
      'Trip still open', (tester) async {
    final (c, _, first) = await start(tester, today: 25);
    Future<String> save(String name, int from, int to, String currency) =>
        tester
            .runAsync(
              () => c
                  .read(tripsRepositoryProvider)
                  .save(
                    name: name,
                    start: dec(from),
                    end: dec(to),
                    budget: Money(10000, 'USD'),
                    currencies: [currency],
                  ),
            )
            .then((id) => id!);
    // No cash of its own.
    await save('Bali', 21, 22, 'IDR');
    await settle(tester);
    expect(c.read(tripToEndProvider)?.id, first);
    final again = await save('Hanoi', 23, 24, 'VND');
    await settle(tester);
    expect(c.read(tripToEndProvider)?.id, again);
    expect(c.read(tripLeftoversProvider(first)), isEmpty);
  });

  group('a Past Trip', () {
    Future<void> seed(ProviderContainer c, String dong) async {
      final repo = c.read(entriesRepositoryProvider);
      Future<void> spend(
        int dongs,
        int day,
        String category,
        String zone, {
        bool oneOff = false,
      }) => repo.logExpense(
        title: 'Thing',
        accountId: dong,
        amount: Money(dongs, 'VND'),
        categoryId: stableId('category/$category'),
        paidDate: dec(day),
        localTime: LocalTime.tryParse('12:00', zone),
        oneOff: oneOff,
      );
      // USD 100, 200, 10; and a USD 110 One-off.
      await spend(2500000, 10, 'food', 'Asia/Ho_Chi_Minh');
      await spend(5000000, 12, 'transport', 'Asia/Ho_Chi_Minh');
      await spend(250000, 20, 'food', 'Asia/Phnom_Penh');
      await spend(
        2750000,
        14,
        'travel_activities',
        'Asia/Ho_Chi_Minh',
        oneOff: true,
      );
    }

    testWidgets('shows its total, average, days, Categories and countries', (
      tester,
    ) async {
      final (c, _, id) = await start(tester, today: 25, seed: seed);
      await open(tester, TripScreen(tripId: id));
      expect(find.text('11 days · Past Trip'), findsOneWidget);
      expect(
        plain(tester, find.byKey(const Key('tripStanding'))),
        'USD 680 saved · under budget',
      );
      Finder within(String key, String text) => find.descendant(
        of: find.byKey(Key(key)),
        matching: find.textContaining(text, findRichText: true),
      );
      // USD 310 over 11 days.
      expect(within('tripAverage', '28.18'), findsOneWidget);
      expect(within('tripSetAside', '110'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const Key('tripCountry.KH')),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(within('tripCountry.VN', '410'), findsOneWidget);
      expect(within('tripCountry.VN', '10 days'), findsOneWidget);
      expect(within('tripCountry.KH', '1 day'), findsOneWidget);
      expect(
        within('tripCategory.${stableId('category/transport')}', '200'),
        findsOneWidget,
      );
      expect(c.read(tripToEndProvider), isNull);
    });

    testWidgets('ended early by mistake, it can go on', (tester) async {
      final (c, _, id) = await start(tester);
      await tester.runAsync(
        () => c.read(tripsRepositoryProvider).end(id, day: dec(18)),
      );
      await settle(tester);
      await open(tester, TripScreen(tripId: id));
      await tap(tester, 'resumeTrip');
      expect((await trip(tester, c)).endedOn, isNull);
      expect(find.byKey(const Key('resumeTrip')), findsNothing);
    });
  });

  testWidgets('both fit a small phone in Arabic at 1.3', (tester) async {
    final (c, dong, id) = await start(
      tester,
      small: true,
      seed: (c, dong) => c
          .read(entriesRepositoryProvider)
          .logExpense(
            title: 'فندق',
            accountId: dong,
            amount: Money(95000000, 'VND'),
            categoryId: stableId('category/lodging'),
            paidDate: dec(12),
            localTime: LocalTime.tryParse('12:00', 'Asia/Ho_Chi_Minh'),
            trip: const Value.absent(),
          )
          .then(
            (_) => c
                .read(entriesRepositoryProvider)
                .logIncome(
                  title: 'x',
                  accountId: dong,
                  amount: Money(95000000, 'VND'),
                  paidDate: dec(12),
                ),
          ),
    );
    await openFromMenu(tester);
    await tap(tester, 'convert.$dong');
    expect(tester.takeException(), isNull);
    await tap(tester, 'keep.$dong');
    await tap(tester, 'endTrip');
    await open(tester, TripScreen(tripId: id));
    expect(tester.takeException(), isNull);
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -900));
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(c.read(tripsProvider).value!.single.endedOn, dec(18));
  });
}
