import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/money.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

void main() {
  late ProviderContainer c;

  Future<void> openAdd(
    WidgetTester tester, {
    String locale = 'en',
    String marks = 'standard',
    double scale = 1.3,
    String currency = 'EGP',
  }) async {
    c = makeContainer();
    await tester.runAsync(
      () => c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: currency),
    );
    await pumpQirsh(
      tester,
      c,
      textScale: scale,
      phoneStorage: {'locale': locale, 'numberMarks': marks},
    );
    await tester.tap(
      find.byTooltip(locale == 'en' ? 'Log Expense' : 'تسجيل مصروف'),
    );
    await settle(tester);
  }

  String amountText(WidgetTester tester) => tester
      .widget<EditableText>(
        find.descendant(
          of: find.byKey(const Key('amount')),
          matching: find.byType(EditableText),
        ),
      )
      .controller
      .text;

  for (final locale in ['en', 'ar']) {
    testWidgets('typing 1000 in the amount shows 1,000 ($locale)', (
      tester,
    ) async {
      await openAdd(tester, locale: locale);
      await tester.enterText(find.byKey(const Key('amount')), '1000');
      expect(amountText(tester), '1,000');
      await tester.enterText(find.byKey(const Key('amount')), '1,000.5');
      expect(amountText(tester), '1,000.5');
    });
  }

  testWidgets('Default groups a EUR amount the European way and saves it', (
    tester,
  ) async {
    await openAdd(tester, currency: 'EUR');
    await tester.enterText(find.byKey(const Key('amount')), '1000,5');
    expect(amountText(tester), '1.000,5');
    await tester.enterText(find.byKey(const Key('amount')), '1.000');
    await tester.enterText(find.byKey(const Key('title')), 'Test');
    await tester.tap(find.text('Save'));
    await settle(tester);
    final balances = await tester.runAsync(
      () => latest(c, balancesProvider.future),
    );
    expect(balances!.single.balance, Money(-100000, 'EUR'));
  });

  testWidgets('"," forces 1,000.50 on a EUR amount', (tester) async {
    await openAdd(tester, currency: 'EUR', marks: 'comma');
    await tester.enterText(find.byKey(const Key('amount')), '1000.5');
    expect(amountText(tester), '1,000.5');
  });

  testWidgets('Arabic-Indic digits stay Arabic-Indic while typing', (
    tester,
  ) async {
    await openAdd(tester, locale: 'ar');
    await tester.enterText(find.byKey(const Key('amount')), '١٢٣٤٥');
    expect(amountText(tester), '١٢٬٣٤٥');
  });

  testWidgets('under the dot format the amount groups with dots and saves', (
    tester,
  ) async {
    await openAdd(tester, marks: 'dot');
    await tester.enterText(find.byKey(const Key('amount')), '1000');
    expect(amountText(tester), '1.000');
    await tester.enterText(find.byKey(const Key('amount')), '1.000,5');
    expect(amountText(tester), '1.000,5');
    await tester.enterText(find.byKey(const Key('amount')), '1.000');
    await tester.enterText(find.byKey(const Key('title')), 'Test');
    await tester.tap(find.text('Save'));
    await settle(tester);
    final balances = await tester.runAsync(
      () => latest(c, balancesProvider.future),
    );
    // "1.000" is one thousand here, not one.
    expect(balances!.single.balance, Money(-100000, 'EGP'));
  });

  testWidgets('"1.000" under Default is not a thousand: Save is refused', (
    tester,
  ) async {
    await openAdd(tester);
    await tester.enterText(find.byKey(const Key('amount')), '1.000');
    await tester.enterText(find.byKey(const Key('title')), 'Test');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('Enter an amount above zero'), findsOneWidget);
  });

  testWidgets('money shows the phone\'s marks on Home', (tester) async {
    c = makeContainer();
    await tester.runAsync(() async {
      await c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP');
    });
    await pumpQirsh(
      tester,
      c,
      phoneStorage: {'locale': 'en', 'numberMarks': 'dot'},
    );
    expect(find.textContaining(RegExp(r'0,00')), findsWidgets);
    expect(find.textContaining('0.00'), findsNothing);
  });
}
