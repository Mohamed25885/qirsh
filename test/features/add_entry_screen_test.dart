import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/widgets/account_sheet.dart';
import 'package:qirsh/core/widgets/widgets.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/money.dart';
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

  testWidgets('many Accounts fit the AccountSheet in Arabic at 1.3x', (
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
    final field = find.descendant(
      of: find.byKey(const Key('accountField')),
      matching: find.byType(InkWell),
    );
    await tester.ensureVisible(field);
    await tester.pumpAndSettle();
    await tester.tap(field);
    await settle(tester);
    expect(find.byType(AccountSheet), findsOneWidget);
    // Every Account is listed, and the last is reachable by scrolling.
    final sheet = find.byType(AccountSheet);
    await tester.scrollUntilVisible(
      find.text('حساب بنكي رقم 5'),
      100,
      scrollable: find.descendant(
        of: sheet,
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text('حساب بنكي رقم 5'), findsOneWidget);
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

    await tester.ensureVisible(find.byKey(const Key('addTag')));
    await tester.tap(find.byKey(const Key('addTag')));
    await settle(tester);
    for (final name in ['work', 'trip']) {
      await tester.enterText(find.byKey(const Key('tagSearch')), name);
      await tester.pump();
      await tester.tap(find.byKey(const Key('createTag')));
      await settle(tester);
    }
    await tester.tap(find.text('Done'));
    await settle(tester);
    expect(find.text('work'), findsOneWidget);
    expect(find.text('trip'), findsOneWidget);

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
    expect(tags.map((t) => t.name), ['work', 'trip']);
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

  for (final (language, tooltip) in [
    ('en', 'Log Expense'),
    ('ar', 'تسجيل مصروف'),
  ]) {
    testWidgets('the Category grid folds away for Income ($language)', (
      tester,
    ) async {
      final c = makeContainer();
      await tester.runAsync(
        () => c
            .read(settingsRepositoryProvider)
            .completeOnboarding(defaultCurrency: 'EGP'),
      );
      await pumpQirsh(
        tester,
        c,
        textScale: 1.3,
        phoneStorage: {'locale': language},
      );
      await tester.tap(find.byTooltip(tooltip));
      await settle(tester);
      final grid = find.byType(CategoryGrid);
      final account = find.byType(InsetGroupedRows).first;
      expect(grid, findsOneWidget);
      final before = tester.getTopLeft(account).dy;
      await tester.tap(find.byKey(const Key('kind.income')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      // Part way: the section is folding, not gone and not jumped.
      final mid = tester.getTopLeft(account).dy;
      expect(mid, lessThan(before));
      await tester.pumpAndSettle();
      expect(grid, findsNothing);
      expect(tester.getTopLeft(account).dy, lessThan(mid));
    });
  }
}
