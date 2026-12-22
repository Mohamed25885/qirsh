import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/data/tables.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry_item.dart';
import 'package:qirsh/domain/local_time.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/features/entries/edit_entry_screen.dart';
import 'package:qirsh/features/entries/entries_providers.dart';
import 'package:qirsh/features/entries/local_time_row.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

/// The "Paid Date and Local Time" row on Add and Edit (ADR 0012).
void main() {
  const cairo = 'Africa/Cairo', hanoi = 'Asia/Ho_Chi_Minh';
  late FakeLocationSource location;
  setUp(() => location = FakeLocationSource(hanoi));

  // 19:14 UTC on the 13th is 02:14 on the 14th in Hanoi.
  final late = DateTime.utc(2026, 12, 13, 19, 14);

  Future<ProviderContainer> start(
    WidgetTester tester, {
    bool arabic = false,
  }) async {
    final c = makeContainer(
      clock: FakeClock()..now = late,
      location: location,
    );
    await tester.runAsync(
      () => c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP'),
    );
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
    return c;
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(tester);
    await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await settle(tester);
  }

  Future<List<EntryItem>> entries(WidgetTester tester, ProviderContainer c) =>
      tester
          .runAsync(() => latest(c, entryItemsProvider.future))
          .then((items) => items!);

  Finder inRow(String text) => find.descendant(
    of: find.byType(LocalTimeRow),
    matching: find.textContaining(text),
  );

  Future<void> pickZone(WidgetTester tester, String search, String zone) async {
    await tap(tester, find.byKey(const Key('pickZone')));
    await tester.enterText(find.byKey(const Key('zoneSearch')), search);
    await settle(tester);
    await tester.tap(find.byKey(Key('zone.$zone')));
    await settle(tester);
  }

  for (final arabic in [false, true]) {
    testWidgets('a 2 a.m. ride in Hanoi is saved on the day there '
        '(${arabic ? 'Arabic' : 'English'})', (tester) async {
      final c = await start(tester, arabic: arabic);
      await openAddExpense(tester);
      await tester.enterText(find.byKey(const Key('amount')), '20');
      await tester.enterText(find.byKey(const Key('title')), 'Ride');
      await settle(tester);
      expect(inRow('02:14'), findsOneWidget);
      expect(inRow(hanoi), findsOneWidget);
      expect(inRow(arabic ? 'هناك' : 'there'), findsOneWidget);
      await tap(tester, find.byKey(const Key('paidDate')));
      expect(tester.takeException(), isNull);
      await tap(tester, find.text(arabic ? 'تم' : 'Done'));
      await tester.tap(find.text(arabic ? 'حفظ' : 'Save'));
      await settle(tester);
      final ride = (await entries(tester, c)).single;
      expect(ride.paidDate, CalendarDay(2026, 12, 14));
      expect(ride.localTime, LocalTime(2, 14, hanoi));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('another time zone moves the day and time with it', (
    tester,
  ) async {
    final c = await start(tester);
    await openAddExpense(tester);
    await tester.enterText(find.byKey(const Key('amount')), '20');
    await tester.enterText(find.byKey(const Key('title')), 'Ride');
    await tap(tester, find.byKey(const Key('paidDate')));
    await pickZone(tester, 'cairo', cairo);
    await tap(tester, find.text('Done'));
    expect(inRow('21:14'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await settle(tester);
    final ride = (await entries(tester, c)).single;
    expect(ride.paidDate, CalendarDay(2026, 12, 13));
    expect(ride.localTime, LocalTime(21, 14, cairo));
  });

  testWidgets('another day drops the time now, and today brings it back', (
    tester,
  ) async {
    final c = await start(tester);
    await openAddExpense(tester);
    await tester.enterText(find.byKey(const Key('amount')), '20');
    await tester.enterText(find.byKey(const Key('title')), 'Ride');
    await tap(tester, find.byKey(const Key('paidDate')));
    Future<void> day(String number) async {
      await tap(tester, find.byKey(const Key('pickDay')));
      await tester.tap(find.text(number));
      await tester.tap(find.text('OK'));
      await settle(tester);
    }

    await day('10');
    expect(find.text('Not set'), findsOneWidget);
    await day('14');
    expect(find.text('Not set'), findsNothing);
    // Told in another zone, it is still the time now.
    await pickZone(tester, 'cairo', cairo);
    await day('10');
    expect(find.text('Not set'), findsOneWidget);
    await tap(tester, find.text('Done'));
    await tester.tap(find.text('Save'));
    await settle(tester);
    final ride = (await entries(tester, c)).single;
    expect(ride.paidDate, CalendarDay(2026, 12, 10));
    expect(ride.localTime, isNull);
  });

  testWidgets('an Entry without a time opens, stays so, and can get one', (
    tester,
  ) async {
    final c = await start(tester);
    await tester.runAsync(
      () => c
          .read(entriesRepositoryProvider)
          .logExpense(
            title: 'Old',
            accountId: AccountsRepository.cashWalletId('EGP'),
            amount: Money(1000, 'EGP'),
            categoryId: stableId('category/food'),
            paidDate: CalendarDay(2026, 12, 1),
          ),
    );
    Future<void> edit() async {
      final entry = (await entries(tester, c)).single;
      Navigator.of(tester.element(find.byType(Scaffold).first)).push(
        MaterialPageRoute<void>(builder: (_) => EditEntryScreen(entry: entry)),
      );
      await settle(tester);
    }

    await edit();
    expect(inRow('Paid Date'), findsOneWidget);
    expect(inRow('Local Time'), findsNothing);
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect((await entries(tester, c)).single.localTime, isNull);

    await edit();
    await tap(tester, find.byKey(const Key('paidDate')));
    await tap(tester, find.byKey(const Key('pickTime')));
    await tester.tap(find.text('OK'));
    await settle(tester);
    await tap(tester, find.text('Done'));
    await tester.tap(find.text('Save'));
    await settle(tester);
    final entry = (await entries(tester, c)).single;
    expect(entry.localTime, LocalTime(12, 0, hanoi));
    expect(entry.paidDate, CalendarDay(2026, 12, 1));
  });

  testWidgets('a phone with no time zone just shows the day', (tester) async {
    location.zone = null;
    await start(tester);
    await openAddExpense(tester);
    expect(inRow('Today'), findsOneWidget);
    await tap(tester, find.byKey(const Key('paidDate')));
    expect(find.byKey(const Key('pickTime')), findsNothing);
  });
}
