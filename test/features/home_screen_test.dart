import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/core/widgets/widgets.dart';
import 'package:qirsh/data/providers.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

void main() {
  testWidgets('one Account shows as the hero only, with no chips', (
    tester,
  ) async {
    final c = makeContainer();
    await tester.runAsync(
      () => c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP'),
    );
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    expect(find.text('CASH WALLET'), findsOneWidget);
    expect(find.text('ACCOUNTS'), findsNothing);
    expect(find.byType(AccountChip), findsNothing);
  });

  testWidgets('with several Accounts, each chip is labelled by its currency', (
    tester,
  ) async {
    final c = makeContainer();
    await tester.runAsync(() async {
      await c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP');
      await c.read(accountsRepositoryProvider).ensureCashWallet('USD');
    });
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    expect(find.byType(AccountChip), findsNWidgets(2));
    expect(find.text('Cash Wallet · EGP'), findsOneWidget);
    expect(find.text('Cash Wallet · USD'), findsOneWidget);
  });
}
