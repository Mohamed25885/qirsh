import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/widgets/currency_sheet.dart';
import 'package:qirsh/data/database.dart';
import 'package:qirsh/data/providers.dart';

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
      expect(find.text('USD · \$'), findsOneWidget);
      expect(find.text('\u20661 USD = EGP 49.30\u2069'), findsOneWidget);
      expect(find.byIcon(Icons.schedule), findsNothing);

      await search(tester, 'EUR');
      expect(find.text('EUR · €'), findsOneWidget);
      expect(find.text('\u20661 EUR = EGP 53.10\u2069'), findsOneWidget);
      expect(find.byIcon(Icons.schedule), findsOneWidget);
      expect(
        find.text(language == 'en' ? 'from Dec 1' : 'من 1 ديسمبر'),
        findsOneWidget,
      );

      // No cached rate: the code alone, no rate line, still a row.
      await search(tester, 'GBP');
      expect(find.text('GBP · £'), findsOneWidget);
      expect(find.textContaining('='), findsNothing);
      expect(find.byIcon(Icons.schedule), findsNothing);

      // No symbol known: the code once.
      await search(tester, 'XOF');
      expect(find.widgetWithText(ListTile, 'XOF'), findsOneWidget);
      expect(find.text('XOF · XOF'), findsNothing);

      expect(tester.takeException(), isNull);
      expect(source.calls, isEmpty, reason: 'the sheet never fetches');
    });
  }

  testWidgets('the Default Currency row shows no rate', (tester) async {
    await open(tester, language: 'en');
    await search(tester, 'EGP');
    expect(find.widgetWithText(ListTile, 'EGP'), findsOneWidget);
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
}
