import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/device_preferences.dart';
import 'package:qirsh/core/widgets/daily_budget_ring.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/data/tables.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/coverage.dart';
import 'package:qirsh/domain/entry_item.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/features/entries/entries_providers.dart';
import 'package:qirsh/features/home/home_screen.dart';
import 'package:qirsh/features/trips/trip_mode.dart';
import 'package:qirsh/features/trips/trip_mode_screen.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

/// Trip Mode in place of Home (#13, ADR 0046). Today is Day 4 of 25; the Trip
/// Budget is USD 1,500 with USD 475 set aside, so USD 41 a day.
void main() {
  CalendarDay dec(int day) => CalendarDay(2026, 12, day);
  final egpWallet = AccountsRepository.cashWalletId('EGP');

  Future<ProviderContainer> start(
    WidgetTester tester, {
    Future<void> Function(ProviderContainer c, String dollars, String dong)?
    seed,
    bool small = false,
    String name = 'Vietnam',
    bool arabicIndic = false,
    bool openEnded = false,
  }) async {
    final c = makeContainer(
      clock: FakeClock()..now = DateTime(2026, 12, 13, 12),
      rates: FakeRateSource()
        ..rates['USD>EGP'] = '50'
        ..rates['EGP>USD'] = '0.02'
        ..rates['VND>EGP'] = '0.002'
        ..rates['VND>USD'] = '0.00004',
    );
    await tester.runAsync(() async {
      await c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP');
      final accounts = c.read(accountsRepositoryProvider);
      final dollars = await accounts.createCashWallet(currency: 'USD');
      final dong = await accounts.createCashWallet(currency: 'VND');
      Future<String> spend(num amount, int day, {bool oneOff = false}) =>
          _spend(c, dollars, 'Set aside', amount, dec(day), oneOff: oneOff);
      final flights = await spend(400, 1);
      final id = await c
          .read(tripsRepositoryProvider)
          .save(
            name: name,
            start: dec(10),
            end: openEnded ? null : dec(10).plusDays(24),
            budget: openEnded ? null : Money(150000, 'USD'),
            dailyBudget: openEnded ? Money(4000, 'USD') : null,
            currencies: const ['VND', 'USD'],
            add: {flights},
          );
      await spend(75, 11, oneOff: true);
      await seed?.call(c, dollars, dong);
      expect(id, isNotEmpty);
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
      phoneStorage: {
        'locale': small ? 'ar' : 'en',
        'arabicIndicDigits': arabicIndic,
      },
    );
    return c;
  }

  String text(WidgetTester tester, String key) => tester
      .widget<Text>(find.byKey(Key(key)))
      .data!
      .replaceAll(RegExp('[\u2066-\u2069]'), '');

  Future<void> down(WidgetTester tester) async {
    await tester.drag(find.byType(ListView).first, const Offset(0, -3000));
    await settle(tester);
  }

  testWidgets('shows the Daily Budget, what is left today and what was saved', (
    tester,
  ) async {
    await start(
      tester,
      seed: (c, dollars, dong) async {
        await _spend(c, dollars, 'Dinner', 122.60, dec(11));
        await _spend(c, dollars, 'Pho', 23.40, dec(13));
      },
    );
    expect(find.byType(TripModeScreen), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);
    expect(find.text('Day 4 of 25'), findsOneWidget);
    expect(text(tester, 'ofDailyBudget'), 'USD 23.40 of USD 41 Daily Budget');
    expect(text(tester, 'tripStanding'), 'USD 18 saved so far · on track');
    expect(
      find.descendant(
        of: find.byKey(const Key('dailyRing')),
        matching: find.textContaining('17.60', findRichText: true),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('catchUpDays')), findsNothing);
    await down(tester);
    expect(text(tester, 'totalToDateHome'), '≈ EGP 7,300');
  });

  testWidgets('at exactly the Daily Budget nothing is over; the ≈ rounds', (
    tester,
  ) async {
    await start(
      tester,
      seed: (c, dollars, dong) async {
        await _spend(c, dollars, 'Pho', 41, dec(13));
        await _spend(c, dollars, 'Tea', 0.01, dec(12));
      },
    );
    expect(
      tester
          .widget<DailyBudgetRing>(find.byKey(const Key('dailyRing')))
          .over,
      isFalse,
    );
    await down(tester);
    // USD 41.01 at 50 is EGP 2,050.50.
    expect(text(tester, 'totalToDateHome'), '≈ EGP 2,051');
  });

  testWidgets('a hostel paid upfront counts a share each night', (
    tester,
  ) async {
    await start(
      tester,
      seed: (c, dollars, dong) => _spend(
        c,
        dollars,
        'Hostel',
        40,
        dec(12),
        coverage: Coverage(dec(12), dec(16), CoverageUnit.nights),
      ),
    );
    expect(text(tester, 'ofDailyBudget'), 'USD 10 of USD 41 Daily Budget');
    // Two nights so far: 164 - 20.
    expect(text(tester, 'tripStanding'), startsWith('USD 144 saved'));
    expect(find.textContaining('spread over 4 nights'), findsOneWidget);
  });

  testWidgets('Arabic digits leave a Title as it was typed', (tester) async {
    await start(
      tester,
      arabicIndic: true,
      seed: (c, dollars, dong) => _spend(
        c,
        dollars,
        'St. Regis 2',
        40,
        dec(12),
        coverage: Coverage(dec(12), dec(16), CoverageUnit.nights),
      ),
    );
    expect(
      find.textContaining(RegExp('St. Regis 2.? spread over ٤ nights')),
      findsOneWidget,
    );
  });

  testWidgets('over budget, a Catch-up over the days left or fewer', (
    tester,
  ) async {
    await start(
      tester,
      seed: (c, dollars, dong) => _spend(c, dollars, 'Spa', 200, dec(11)),
    );
    expect(
      text(tester, 'tripStanding'),
      'USD 36 over · spend about USD 39/day for the next 21 days to get back '
      'on track',
    );
    await tester.tap(find.byKey(const Key('catchUpDays')));
    await settle(tester);
    await tester.tap(find.text('4 days'));
    await settle(tester);
    expect(text(tester, 'tripStanding'), contains('about USD 32/day'));
    expect(find.text('Over 4 days'), findsOneWidget);
  });

  testWidgets('with no last day it counts up, and a Catch-up is over up to 14 '
      'days (#130)', (tester) async {
    await start(
      tester,
      openEnded: true,
      seed: (c, dollars, dong) => _spend(c, dollars, 'Spa', 200, dec(11)),
    );
    expect(find.text('Day 4'), findsOneWidget);
    expect(text(tester, 'ofDailyBudget'), 'USD 0 of USD 40 Daily Budget');
    expect(
      text(tester, 'tripStanding'),
      'USD 40 over · spend about USD 37/day for the next 14 days to get back '
      'on track',
    );
    await tester.tap(find.byKey(const Key('catchUpDays')));
    await settle(tester);
    expect(find.text('7 days'), findsOneWidget);
    await tester.tap(find.text('3 days'));
    await settle(tester);
    expect(text(tester, 'tripStanding'), contains('about USD 26/day'));
    await down(tester);
    expect(find.byKey(const Key('leftInPool')), findsNothing);
    expect(find.text('Daily Pool'), findsNothing);
    expect(find.text('Total to date'), findsOneWidget);

    await tester.tap(find.byKey(const Key('tripMenu')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('endTripNow')));
    await settle(tester);
    expect(text(tester, 'endTripDay'), 'Day 4');
  });

  testWidgets('home life stays off it: Entries, cash and the bottom bar', (
    tester,
  ) async {
    late String vnd;
    await start(
      tester,
      seed: (c, dollars, dong) async {
        vnd = dong;
        await _spend(c, dollars, 'Pho', 5, dec(13));
        final id = await _spend(c, egpWallet, 'Netflix', 200, dec(13));
        await c
            .read(entriesRepositoryProvider)
            .update(id, trip: const Value(null));
        // On the Trip, but not spent there in cash from home.
        final entries = c.read(entriesRepositoryProvider);
        await entries.logExchange(
          title: 'Exchange',
          fromAccountId: egpWallet,
          toAccountId: dong,
          sent: Money(100000, 'EGP'),
          received: Money(500000, 'VND'),
          paidDate: dec(13),
        );
        await entries.logExpense(
          title: 'Fee',
          accountId: egpWallet,
          amount: Money(3000, 'EGP'),
          categoryId: stableId('category/fees'),
          paidDate: dec(13),
        );
      },
    );
    expect(find.text('Entries'), findsNothing);
    expect(find.byKey(Key('tripCash.$egpWallet')), findsNothing);
    expect(find.byKey(Key('tripCash.$vnd')), findsOneWidget);
    await down(tester);
    expect(find.text('Pho'), findsOneWidget);
    expect(find.text('Netflix'), findsNothing);
  });

  testWidgets('one tap goes Home and one tap comes back; Pause outlives the '
      'app', (tester) async {
    final c = await start(tester);
    // The upcoming Trip's switch doesn't touch the active one's card (#131).
    await c.read(upcomingTripCardProvider.notifier).set(false);
    await tester.tap(find.byKey(const Key('homeMode')));
    await settle(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
    await tester.tap(find.byKey(const Key('homeTrip')));
    await settle(tester);
    expect(find.byType(TripModeScreen), findsOneWidget);

    await tester.tap(find.byKey(const Key('tripMenu')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('pauseTrip')));
    await settle(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
    // A new start reads it back from the phone.
    c.invalidate(pausedTripProvider);
    await settle(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
    await tester.tap(find.byKey(const Key('homeTrip')));
    await settle(tester);
    expect(find.byType(TripModeScreen), findsOneWidget);
  });

  testWidgets('quick entry is in the Trip\'s last-used currency', (
    tester,
  ) async {
    final c = await start(
      tester,
      seed: (c, dollars, dong) => _spend(c, dong, 'Tea', 20000, dec(12)),
    );
    expect(text(tester, 'quickEntryCurrency'), 'VND');
    await tester.enterText(find.byKey(const Key('quickEntryField')), '150 pho');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle(tester);
    await tester.tap(find.textContaining('Save').last);
    await settle(tester);
    final all = await tester.runAsync<List<EntryItem>>(
      () => latest(c, entryItemsProvider.future),
    );
    expect(all!.first.amount, Money(150000, 'VND'));
    expect(all.first.tripId, isNotNull);
    // In the Trip Budget's currency, with what was paid under it.
    await down(tester);
    expect(find.textContaining('6.00', findRichText: true), findsWidgets);
  });

  for (final (what, spent) in [
    ('under', 20),
    ('over', 900),
    ('far over', 5000),
  ]) {
    testWidgets('fits a small phone in Arabic at 1.3, $what budget', (
      tester,
    ) async {
      await start(
        tester,
        small: true,
        name: 'رحلة عائلية طويلة إلى فيتنام وتايلاند',
        seed: (c, dollars, dong) async {
          await _spend(
            c,
            dollars,
            'فندق في وسط المدينة القديمة',
            spent,
            dec(12),
          );
          await _spend(c, dong, 'عشاء مع الأصدقاء في السوق', 1250000, dec(13));
        },
      );
      expect(find.byType(TripModeScreen), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.byKey(const Key('dailyRing')))),
        TextDirection.rtl,
      );
      expect(tester.takeException(), isNull);
      await down(tester);
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('leftInPool')), findsOneWidget);
    });
  }
}

Future<String> _spend(
  ProviderContainer c,
  String account,
  String title,
  num amount,
  CalendarDay day, {
  bool oneOff = false,
  Coverage? coverage,
}) async {
  final currency =
      (await c.read(accountsRepositoryProvider).watchBalances().first)
          .firstWhere((b) => b.account.id == account)
          .account
          .currency;
  final unit = Money.decimalsOf(currency) == 0 ? 1 : 100;
  return c
      .read(entriesRepositoryProvider)
      .logExpense(
        title: title,
        accountId: account,
        amount: Money((amount * unit).round(), currency),
        categoryId: stableId('category/food'),
        paidDate: day,
        coverage: coverage,
        oneOff: oneOff,
      );
}
