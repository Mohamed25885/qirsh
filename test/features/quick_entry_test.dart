import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/widgets/money_text.dart';
import 'package:qirsh/core/widgets/widgets.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/entry_item.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/rate.dart';
import 'package:qirsh/features/entries/entries_providers.dart';
import 'package:qirsh/features/entries/foreign_spend.dart';
import 'package:qirsh/features/home/home_screen.dart';
import 'package:qirsh/features/quick_entry/quick_entry.dart';
import 'package:qirsh/features/quick_entry/quick_entry_confirm_screen.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

Future<ProviderContainer> start(
  WidgetTester tester,
  String currency, {
  bool arabic = false,
  double textScale = 1,
  FakeRateSource? rates,
  Future<void> Function(ProviderContainer c)? seed,
}) async {
  final c = makeContainer(rates: rates);
  await tester.runAsync(() async {
    await c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: currency);
    await seed?.call(c);
  });
  await pumpQirsh(
    tester,
    c,
    textScale: textScale,
    phoneStorage: {'locale': arabic ? 'ar' : 'en'},
  );
  return c;
}

Future<void> type(WidgetTester tester, String line) async {
  await tester.enterText(find.byKey(const Key('quickEntryField')), line);
  await tester.testTextInput.receiveAction(TextInputAction.send);
  // The parser reads the database first, which is real I/O.
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }
  await settle(tester);
}

Future<List<EntryItem>> expenses(
  WidgetTester tester,
  ProviderContainer c,
) async {
  final items = await tester.runAsync(
    () => latest(c, entryItemsProvider.future),
  );
  return items!;
}

void main() {
  testWidgets('a line opens the confirm screen, and Save records the Expense', (
    tester,
  ) async {
    final c = await start(tester, 'EGP');
    await type(tester, '12.5 coffee');
    expect(find.byType(QuickEntryConfirmScreen), findsOneWidget);
    expect(find.text('Confirm Expense'), findsOneWidget);
    expect(
      tester.widget<MoneyText>(find.byType(MoneyText).first).money,
      Money(1250, 'EGP'),
    );
    // Nothing is saved until Save.
    expect(await expenses(tester, c), isEmpty);

    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.byType(QuickEntryConfirmScreen), findsNothing);
    final saved = (await tester.runAsync(
      () => latest(c, entryItemsProvider.future),
    ))!;
    expect(saved.single.amount, Money(1250, 'EGP'));
    final food = (await tester.runAsync(
      () => latest(c, categoriesProvider.future),
    ))!.first;
    expect(saved.single.categoryId, food.id);
    // The line is cleared once it is saved.
    expect(find.text('12.5 coffee'), findsNothing);
  });

  testWidgets('Cancel saves nothing and keeps the line', (tester) async {
    final c = await start(tester, 'EGP');
    await type(tester, '12.5 coffee');
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(await expenses(tester, c), isEmpty);
    expect(find.text('12.5 coffee'), findsOneWidget);
  });

  testWidgets('a line that is not clear says so and saves nothing', (
    tester,
  ) async {
    final c = await start(tester, 'EGP');
    await type(tester, 'coffee');
    expect(find.byType(QuickEntryConfirmScreen), findsNothing);
    expect(find.textContaining("Couldn't read that"), findsOneWidget);
    expect(await expenses(tester, c), isEmpty);
    expect(find.text('coffee'), findsOneWidget);
  });

  testWidgets('an amount in another currency than its card shows the rate and '
      'the fee field', (tester) async {
    late String nbe;
    final c = await start(
      tester,
      'EGP',
      rates: FakeRateSource()..rates['USD>EGP'] = '49.4',
      seed: (c) async {
        final repo = c.read(accountsRepositoryProvider);
        nbe = await repo.createBankAccount(name: 'NBE', currency: 'EGP');
        await repo.addDebitCard(nbe, name: 'Platinum', last4: '4521');
      },
    );
    await type(tester, '20 usd taxi 4521');
    expect(find.byType(QuickEntryConfirmScreen), findsOneWidget);
    expect(find.byType(ForeignSpendCard), findsOneWidget);
    // One rate says it all: no second one into the Default Currency.
    expect(find.byKey(const Key('dayRate')), findsNothing);
    await tester.enterText(find.byKey(const Key('foreignFee')), '30');
    await settle(tester);
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await settle(tester);
    final saved = await expenses(tester, c);
    expect(
      {for (final e in saved) (e.amount, e.original, e.legs.single.accountId)},
      {
        (Money(98800, 'EGP'), Money(2000, 'USD'), nbe),
        (Money(3000, 'EGP'), null, nbe),
      },
    );
  });

  testWidgets('before the app is set up, a line is ignored, not thrown', (
    tester,
  ) async {
    final c = makeContainer(); // no onboarding: there are no settings yet
    bool? result;
    // Home keeps the context loaded; so does this.
    final sub = c.listen(quickEntryContextProvider, (_, _) {});
    addTearDown(sub.close);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          home: Consumer(
            builder: (context, ref, _) => TextButton(
              onPressed: () async =>
                  result = await runQuickEntry(context, ref, '12.5 coffee'),
              child: const Text('go'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    for (var i = 0; i < 20 && result == null; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
    expect(result, isFalse);
    expect(tester.takeException(), isNull);
    expect(find.byType(QuickEntryConfirmScreen), findsNothing);
  });

  testWidgets('a foreign amount shows its fetched Day\'s Rate and saves it', (
    tester,
  ) async {
    final c = await start(
      tester,
      'EGP',
      rates: FakeRateSource()..rates['USD>EGP'] = '54.2',
    );
    await type(tester, '10 usd coffee');
    expect(find.byKey(const Key('dayRate')), findsOneWidget);
    expect(find.textContaining('54.2'), findsWidgets);
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect((await expenses(tester, c)).single.amount, Money(1000, 'USD'));
    final db = c.read(databaseProvider);
    final entry = (await tester.runAsync(
      () => db.select(db.entries).getSingle(),
    ))!;
    expect(entry.dayRate, '54.2');
    expect(entry.dayRateKind, RateKind.fetched);
  });

  testWidgets('offline with no rate, a typed rate lets the Expense save', (
    tester,
  ) async {
    final source = FakeRateSource()..offline = true;
    final c = await start(tester, 'EGP', rates: source);
    await type(tester, '10 usd coffee');
    expect(find.text('No rate yet. Tap to type one.'), findsOneWidget);

    // Save asks for a rate, and saves nothing.
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('Type a rate to save'), findsOneWidget);
    expect(find.byType(QuickEntryConfirmScreen), findsOneWidget);
    expect(await expenses(tester, c), isEmpty);

    await tester.ensureVisible(find.byKey(const Key('dayRate')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('dayRate')));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('rateField')), '48.5');
    await tester.tap(find.text('OK'));
    await settle(tester);
    expect(find.text('Type a rate to save'), findsNothing);
    await tester.tap(find.text('Save'));
    await settle(tester);

    expect(find.byType(QuickEntryConfirmScreen), findsNothing);
    final db = c.read(databaseProvider);
    final entry = (await tester.runAsync(
      () => db.select(db.entries).getSingle(),
    ))!;
    expect(entry.dayRate, '48.5');
    expect(entry.dayRateKind, RateKind.manual);
    expect((await expenses(tester, c)).single.amount, Money(1000, 'USD'));
  });

  testWidgets('a mixed-script Account name is isolated on the confirm screen', (
    tester,
  ) async {
    const name = 'NBE بنك الأهلي المصري الدولي';
    await start(
      tester,
      'EGP',
      arabic: true,
      textScale: 1.3,
      seed: (c) async {
        final repo = c.read(accountsRepositoryProvider);
        final id = await repo.createBankAccount(name: name, currency: 'EGP');
        await repo.addDebitCard(id, name: 'Platinum', last4: '4521');
      },
    );
    await type(tester, '٢٠ قهوة 4521');
    expectRtl(tester, QuickEntryConfirmScreen);
    final label = find.text('\u2068$name\u2069');
    await tester.scrollUntilVisible(
      label,
      100,
      scrollable: find.byType(Scrollable).first,
    );
    expect(label, findsOneWidget);
  });

  testWidgets('with Thousands Shorthand on, 150 pho in VND is 150,000', (
    tester,
  ) async {
    final c = await start(tester, 'VND');
    await type(tester, '150 pho');
    expect(
      tester.widget<MoneyText>(find.byType(MoneyText).first).money,
      Money(150000, 'VND'),
    );
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect((await expenses(tester, c)).single.amount, Money(150000, 'VND'));
  });

  testWidgets('a corrected Category is suggested for the same keyword next', (
    tester,
  ) async {
    final c = await start(tester, 'EGP');
    final categories = (await tester.runAsync(
      () => latest(c, categoriesProvider.future),
    ))!;
    final groceries = categories.firstWhere((x) => x.builtIn == 'groceries');

    await type(tester, '40 pho');
    await tester.tap(find.text('Groceries'));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await settle(tester);

    await type(tester, '55 pho');
    await tester.tap(find.text('Save'));
    await settle(tester);

    final saved = await expenses(tester, c);
    expect(saved.map((e) => e.categoryId), [groceries.id, groceries.id]);
  });

  testWidgets('a line in Arabic works right-to-left on a small phone at 1.3', (
    tester,
  ) async {
    final c = await start(tester, 'EGP', arabic: true, textScale: 1.3);
    expectRtl(tester, HomeScreen);
    expect(find.byType(QuickEntryBar), findsOneWidget);

    await type(tester, '٨٥ قهوة كاش');
    expectRtl(tester, QuickEntryConfirmScreen);
    expect(find.text('تأكيد المصروف'), findsOneWidget);
    expect(
      tester.widget<MoneyText>(find.byType(MoneyText).first).money,
      Money(8500, 'EGP'),
    );
    await tester.tap(find.text('حفظ'));
    await settle(tester);
    expect((await expenses(tester, c)).single.amount, Money(8500, 'EGP'));

    // A line that can't be read shows its message without overflow.
    await type(tester, 'قهوة');
    expect(find.textContaining('ما فهمت'), findsOneWidget);
  });

  testWidgets('a large amount fits on a small phone in Arabic at 1.3', (
    tester,
  ) async {
    await start(tester, 'VND', arabic: true, textScale: 1.3);
    await type(tester, '١٥٠k فو');
    expectRtl(tester, QuickEntryConfirmScreen);
    await tester.tap(find.text('إلغاء'));
    await settle(tester);
  });
}
