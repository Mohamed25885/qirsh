import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/widgets/currency_sheet.dart';
import 'package:qirsh/data/database.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/features/shell/main_shell.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

void main() {
  late FakeRateSource source;
  late ProviderContainer c;

  setUp(() {
    source = FakeRateSource();
    c = makeContainer(rates: source);
  });

  Future<void> open(
    WidgetTester tester, {
    required String language,
    double scale = 1.3,
    bool arabicIndic = false,
  }) async {
    await tester.runAsync(() async {
      await c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP');
      final db = c.read(databaseProvider);
      Future<void> put(String base, String day, String rate) => db
          .into(db.cachedRates)
          .insert(
            CachedRatesCompanion.insert(
              base: base,
              quote: 'EGP',
              day: day,
              rate: rate,
            ),
          );
      await put('USD', '2026-12-12', '49.3'); // today: fresh
      await put('EUR', '2026-12-01', '53.1'); // older
      await put('EUR', '2026-11-20', '52'); // the latest one wins
    });
    await pumpQirsh(
      tester,
      c,
      textScale: scale,
      phoneStorage: {
        'locale': language,
        if (arabicIndic) 'arabicIndicDigits': true,
      },
    );
    showCurrencySheet(tester.element(find.byType(Scaffold).first));
    await settle(tester);
  }

  Future<void> search(WidgetTester tester, String code) async {
    await tester.enterText(
      find.descendant(
        of: find.byType(CurrencySheet),
        matching: find.byType(TextField),
      ),
      code,
    );
    await settle(tester);
  }

  for (final language in ['en', 'ar']) {
    testWidgets('$language: symbol, fresh rate, older rate, no rate', (
      tester,
    ) async {
      await open(tester, language: language);
      await search(tester, 'USD');
      expect(find.text('USD · \u2068\$\u2069'), findsOneWidget);
      expect(find.text('\u20661 USD = EGP 49.30\u2069'), findsOneWidget);
      expect(find.byIcon(Icons.schedule), findsNothing);

      await search(tester, 'EUR');
      expect(find.text('EUR · \u2068€\u2069'), findsOneWidget);
      expect(find.text('\u20661 EUR = EGP 53.10\u2069'), findsOneWidget);
      expect(find.byIcon(Icons.schedule), findsOneWidget);
      expect(
        find.text(language == 'en' ? 'from Dec 1' : 'من 1 ديسمبر'),
        findsOneWidget,
      );

      // No cached rate: the code alone, no rate line, still a row.
      await search(tester, 'GBP');
      expect(find.text('GBP · \u2068£\u2069'), findsOneWidget);
      expect(find.textContaining('='), findsNothing);
      expect(find.byIcon(Icons.schedule), findsNothing);

      expect(tester.takeException(), isNull);
      expect(source.calls, isEmpty, reason: 'the sheet never fetches');
    });
  }

  testWidgets('the Default Currency row shows no rate', (tester) async {
    await open(tester, language: 'en');
    await search(tester, 'EGP');
    expect(find.text('EGP · \u2068E£\u2069'), findsOneWidget);
    expect(find.textContaining('='), findsNothing);
  });

  testWidgets('Arabic-Indic digits in the rate', (tester) async {
    await open(tester, language: 'ar', arabicIndic: true);
    await search(tester, 'USD');
    expect(find.text('\u2066١ USD = EGP ٤٩٫٣٠\u2069'), findsOneWidget);
  });

  testWidgets('a currency with no rate can still be picked', (tester) async {
    await open(tester, language: 'en');
    await search(tester, 'GBP');
    await tester.tap(find.byKey(const Key('currency.GBP')));
    await settle(tester);
    expect(find.byType(CurrencySheet), findsNothing);
  });

  testWidgets('ar at 1.3: an older rate keeps its LTR run and fits', (
    tester,
  ) async {
    await open(tester, language: 'ar');
    await search(tester, 'EUR');
    final row = find.byKey(const Key('currency.EUR'));
    expect(
      find.descendant(of: row, matching: find.byIcon(Icons.schedule)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: row, matching: find.text('من 1 ديسمبر')),
      findsOneWidget,
    );
    final text = tester.widget<Text>(
      find.descendant(of: row, matching: find.textContaining('= EGP')),
    );
    expect(text.data, startsWith('\u2066'));
    expect(text.data, endsWith('\u2069'));
    expect(tester.getSize(row).width, lessThanOrEqualTo(320));
    expect(tester.takeException(), isNull);
  });

  testWidgets('opening Qirsh saves every rate, and an open list gets them; '
      'so does coming back the next day', (tester) async {
    final clock = FakeClock();
    c = makeContainer(clock: clock, rates: source);
    source.all['EGP'] = {
      for (final code in Money.currencies)
        if (code != 'EGP') code: '0.5',
    };
    source.offline = true;
    await open(tester, language: 'en');
    await search(tester, 'GBP');
    expect(find.textContaining('='), findsNothing);

    Future<void> comeBack() async {
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);
    }

    source.offline = false;
    await comeBack();
    expect(find.text('\u20661 GBP = EGP 2.00\u2069'), findsOneWidget);
    final calls = source.allCalls.length;
    await comeBack();
    expect(source.allCalls.length, calls, reason: 'once a day');

    clock.now = clock.now.add(const Duration(days: 1));
    await comeBack();
    expect(source.allCalls.length, calls + 1);
    expect(find.byIcon(Icons.schedule), findsNothing);
  });

  testWidgets("another Default Currency gets its own rates", (tester) async {
    source.all['EGP'] = {'GBP': '0.5'};
    source.all['USD'] = {'GBP': '0.8'};
    await open(tester, language: 'en');
    await tester.runAsync(
      () => c.read(settingsRepositoryProvider).setDefaultCurrency('USD'),
    );
    await settle(tester);
    await search(tester, 'GBP');
    expect(source.allCalls.last, 'USD');
    expect(find.text('\u20661 GBP = USD 1.25\u2069'), findsOneWidget);
  });

  testWidgets('a Default Currency changed on a screen over the shell gets its '
      'rates in the list opened there', (tester) async {
    source.all['EGP'] = {'GBP': '0.5'};
    source.all['USD'] = {'GBP': '0.8'};
    await open(tester, language: 'en');
    final nav = Navigator.of(tester.element(find.byType(CurrencySheet)))..pop();
    await settle(tester);
    nav.push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('over the shell')),
      ),
    );
    await settle(tester);
    // Past the page's own motion, the shell is hidden and its providers rest.
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
    expect(find.byType(MainShell), findsNothing);
    await tester.runAsync(
      () => c.read(settingsRepositoryProvider).setDefaultCurrency('USD'),
    );
    await settle(tester);
    showCurrencySheet(tester.element(find.text('over the shell')));
    await settle(tester);
    await search(tester, 'GBP');
    expect(find.text('\u20661 GBP = USD 1.25\u2069'), findsOneWidget);
  });
}
