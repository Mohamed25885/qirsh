import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/features/home/home_providers.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

void main() {
  testWidgets('tapping Save twice logs the Expense once', (tester) async {
    final c = makeContainer();
    await tester.runAsync(
      () => c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP'),
    );
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});

    await tester.tap(find.byTooltip('Log Expense'));
    await settle(tester);
    await tester.enterText(find.byType(TextFormField), '10');
    // Two taps before the screen can redraw.
    await tester.tap(find.text('Save'));
    await tester.tap(find.text('Save'), warnIfMissed: false);
    await settle(tester);

    final balances = await tester.runAsync(
      () => latest(c, balancesProvider.future),
    );
    expect(balances!.single.balance, Money(-1000, 'EGP'));
  });

  testWidgets('the amount hint follows the digits setting', (tester) async {
    final c = makeContainer();
    await tester.runAsync(
      () => c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP'),
    );
    await pumpQirsh(
      tester,
      c,
      phoneStorage: {'locale': 'en', 'arabicIndicDigits': true},
    );
    await tester.tap(find.byTooltip('Log Expense'));
    await settle(tester);
    expect(find.text('٠'), findsOneWidget);
    expect(find.text('0'), findsNothing);
  });
}
