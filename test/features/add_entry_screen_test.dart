import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/widgets/widgets.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/features/entries/add_entry_screen.dart';
import 'package:qirsh/features/entries/entries_providers.dart';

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
    await tester.enterText(find.byKey(const Key('amount')), '10');
    await tester.enterText(find.byKey(const Key('title')), 'Test');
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

  testWidgets('many Accounts scroll on the Expense form in Arabic at 1.3x', (
    tester,
  ) async {
    final c = makeContainer();
    await tester.runAsync(() async {
      await c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP');
      final accounts = c.read(accountsRepositoryProvider);
      for (var i = 1; i <= 5; i++) {
        await accounts.createBankAccount(
          name: 'حساب بنكي رقم $i',
          currency: 'EGP',
        );
      }
    });
    await pumpQirsh(tester, c, textScale: 1.3, phoneStorage: {'locale': 'ar'});
    await tester.tap(find.byTooltip('تسجيل مصروف'));
    await settle(tester);
    expect(
      find.descendant(
        of: find.byType(AddEntryScreen),
        matching: find.byType(AccountChip, skipOffstage: false),
      ),
      findsNWidgets(6),
    );
    // The last chip is reachable by scrolling the row.
    await tester.dragUntilVisible(
      find.text('حساب بنكي رقم 5'),
      find.byType(Scrollable).at(1),
      const Offset(300, 0),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('an Expense takes a new Category and Tags added on the form', (
    tester,
  ) async {
    final c = makeContainer();
    await tester.runAsync(
      () => c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP'),
    );
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    await tester.tap(find.byTooltip('Log Expense'));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('amount')), '10');
    await tester.enterText(find.byKey(const Key('title')), 'Test');

    await tester.ensureVisible(find.text('New Category'));
    await tester.tap(find.text('New Category'));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('nameField')), 'Pets');
    await tester.tap(find.text('OK'));
    await settle(tester);
    expect(find.text('Pets'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('tags')));
    await tester.tap(find.byKey(const Key('tags')));
    await settle(tester);
    for (final name in ['work', 'trip']) {
      await tester.tap(find.text('New Tag'));
      await settle(tester);
      await tester.enterText(find.byKey(const Key('nameField')), name);
      await tester.tap(find.text('OK'));
      await settle(tester);
    }
    await tester.tap(find.text('Done'));
    await settle(tester);
    expect(find.text('trip, work'), findsOneWidget);

    await tester.tap(find.text('Save'));
    await settle(tester);

    final items = await tester.runAsync(
      () => latest(c, entryItemsProvider.future),
    );
    final categories = await tester.runAsync(
      () => latest(c, categoriesProvider.future),
    );
    final tags = await tester.runAsync(() => latest(c, tagsProvider.future));
    expect(items!.single.categoryId, categories!.last.id);
    expect(categories.last.name, 'Pets');
    expect(items.single.tagIds, {for (final t in tags!) t.id});
    expect(tags.map((t) => t.name), ['trip', 'work']);
  });

  testWidgets('the five types stay on one line in Arabic at 1.3x', (
    tester,
  ) async {
    final c = makeContainer();
    await tester.runAsync(
      () => c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP'),
    );
    await pumpQirsh(tester, c, textScale: 1.3, phoneStorage: {'locale': 'ar'});
    await tester.tap(find.byTooltip('تسجيل مصروف'));
    await settle(tester);
    final tops = {
      for (final kind in [
        'expense',
        'income',
        'refund',
        'transfer',
        'exchange',
      ])
        tester.getTopLeft(find.byKey(Key('kind.$kind'))).dy,
    };
    expect(tops, hasLength(1));
    expect(
      find.ancestor(
        of: find.byKey(const Key('kind.exchange')),
        matching: find.byType(ChipRow),
      ),
      findsOneWidget,
    );
  });
}
