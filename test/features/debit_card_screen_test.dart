import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/widgets/account_sheet.dart';
import 'package:qirsh/data/database.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry_item.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/features/accounts/accounts_providers.dart';
import 'package:qirsh/features/entries/entries_providers.dart';
import 'package:qirsh/features/entries/edit_entry_screen.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

void main() {
  late ProviderContainer c;
  late String bank, visa, meeza, food;

  Future<void> seed(
    WidgetTester tester, {
    bool paid = false,
    List<Override> overrides = const [],
  }) async {
    c = makeContainer(overrides: overrides);
    await tester.runAsync(() async {
      await c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP');
      final accounts = c.read(accountsRepositoryProvider);
      bank = await accounts.createBankAccount(name: 'CIB', currency: 'EGP');
      await accounts.createBankAccount(name: 'NBE', currency: 'EGP');
      visa = await accounts.addDebitCard(bank, name: 'Visa', last4: '1234');
      meeza = await accounts.addDebitCard(bank, name: 'Meeza', last4: '5678');
      food = (await latest(c, categoriesProvider.future)).first.id;
      if (paid) {
        await c
            .read(entriesRepositoryProvider)
            .logExpense(
              title: 'Lunch',
              accountId: bank,
              amount: Money(8500, 'EGP'),
              categoryId: food,
              paidDate: CalendarDay(2026, 12, 12),
              debitCardId: visa,
            );
      }
    });
  }

  Future<void> tapIt(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await settle(tester);
  }

  /// Opens the AccountSheet from the Account field and picks [name].
  Future<void> pickAccount(WidgetTester tester, String name) async {
    await tapIt(
      tester,
      find.descendant(
        of: find.byKey(const Key('accountField')),
        matching: find.byType(InkWell),
      ),
    );
    await tapIt(
      tester,
      find.descendant(
        of: find.byType(AccountSheet),
        matching: find.text(name),
      ),
    );
  }

  Finder chip(String id) => find.byKey(Key('debitCard.$id'));
  bool selected(WidgetTester tester, String id) =>
      tester.widget<ChoiceChip>(chip(id)).selected;

  for (final (locale, log, entries) in [
    ('en', 'Log Expense', 'Entries'),
    ('ar', 'تسجيل مصروف', 'القيود'),
  ]) {
    testWidgets('Add Expense: cards show for a Bank Account, pick and clear '
        '($locale, 1.3x)', (tester) async {
      await seed(tester);
      await pumpQirsh(
        tester,
        c,
        textScale: 1.3,
        phoneStorage: {'locale': locale},
      );
      await tester.tap(find.byTooltip(log));
      await settle(tester);
      // The Cash Wallet has no cards.
      expect(chip(visa), findsNothing);
      await pickAccount(tester, 'CIB');
      expect(chip(visa), findsOneWidget);
      expect(chip(meeza), findsOneWidget);
      expect(find.textContaining('••1234'), findsOneWidget);
      expect(selected(tester, visa), isFalse);
      await tapIt(tester, chip(visa));
      expect(selected(tester, visa), isTrue);
      await tapIt(tester, chip(meeza));
      expect(selected(tester, visa), isFalse);
      expect(selected(tester, meeza), isTrue);
      // Tapping the selected chip clears it.
      await tapIt(tester, chip(meeza));
      expect(selected(tester, meeza), isFalse);
      // Another Account clears the card, and one with no cards shows none.
      await tapIt(tester, chip(visa));
      await pickAccount(tester, 'NBE');
      expect(chip(visa), findsNothing);
      await pickAccount(tester, 'CIB');
      expect(selected(tester, visa), isFalse);
    });

    testWidgets('Add Expense: the picked card is saved ($locale, 1.3x)', (
      tester,
    ) async {
      await seed(tester);
      await pumpQirsh(
        tester,
        c,
        textScale: 1.3,
        phoneStorage: {'locale': locale},
      );
      await tester.tap(find.byTooltip(log));
      await settle(tester);
      await pickAccount(tester, 'CIB');
      await tapIt(tester, chip(meeza));
      await tester.enterText(find.byKey(const Key('amount')), '10');
      await tester.enterText(find.byKey(const Key('title')), 'Test');
      FocusManager.instance.primaryFocus?.unfocus();
      await settle(tester);
      await tester.tap(find.byType(FilledButton));
      await settle(tester);
      final items = await tester.runAsync(
        () => latest(c, entryItemsProvider.future),
      );
      expect(items!.single.debitCardId, meeza);
    });

    testWidgets('the row reads ••1234 and Edit changes and clears it '
        '($locale, 1.3x)', (tester) async {
      await seed(tester, paid: true);
      await pumpQirsh(
        tester,
        c,
        textScale: 1.3,
        phoneStorage: {'locale': locale},
      );
      await tester.tap(find.byTooltip(entries));
      await settle(tester);
      expect(find.textContaining('••1234'), findsOneWidget);
      await tapIt(tester, find.text('Lunch'));
      expect(find.byType(EditEntryScreen), findsOneWidget);
      expect(selected(tester, visa), isTrue);
      await tapIt(tester, chip(visa));
      await tester.tap(find.byType(FilledButton));
      await settle(tester);
      expect(find.textContaining('••1234'), findsNothing);
      expect(find.text('Lunch'), findsOneWidget);
      Future<EntryItem> only() async =>
          (await tester.runAsync(() => latest(c, entryItemsProvider.future)))!
              .single;
      expect((await only()).debitCardId, isNull);
    });
  }

  testWidgets('a deleted card leaves its Entry readable, with no card line', (
    tester,
  ) async {
    await seed(tester, paid: true);
    await tester.runAsync(
      () => c.read(accountsRepositoryProvider).deleteDebitCard(visa),
    );
    await pumpQirsh(tester, c, textScale: 1.3, phoneStorage: {'locale': 'en'});
    await tester.tap(find.byTooltip('Entries'));
    await settle(tester);
    expect(find.text('Lunch'), findsOneWidget);
    expect(find.textContaining('••'), findsNothing);
    // Edit opens, shows the remaining card unselected, and saves.
    await tapIt(tester, find.text('Lunch'));
    expect(selected(tester, meeza), isFalse);
    await tester.tap(find.byType(FilledButton));
    await settle(tester);
    expect(find.byType(EditEntryScreen), findsNothing);
  });

  testWidgets('saving an edit before the cards have loaded keeps the card', (
    tester,
  ) async {
    // The cards never arrive: the form shows no chips.
    final never = StreamController<List<DebitCard>>();
    addTearDown(never.close);
    await seed(
      tester,
      paid: true,
      overrides: [debitCardsProvider.overrideWith((ref) => never.stream)],
    );
    await pumpQirsh(tester, c, textScale: 1.3, phoneStorage: {'locale': 'en'});
    await tester.tap(find.byTooltip('Entries'));
    await settle(tester);
    await tester.tap(find.text('Lunch'));
    await settle(tester);
    expect(find.byType(EditEntryScreen), findsOneWidget);
    expect(chip(visa), findsNothing);
    await tester.tap(find.byType(FilledButton));
    await settle(tester);
    expect(find.byType(EditEntryScreen), findsNothing);
    final items = await tester.runAsync(
      () => latest(c, entryItemsProvider.future),
    );
    expect(items!.single.debitCardId, visa);
  });

  for (final locale in ['en', 'ar']) {
    testWidgets('a long Category and many Tags ellipsize after the card, '
        'without overflow ($locale, 1.3x)', (tester) async {
      await seed(tester);
      await tester.runAsync(() async {
        final category = await c
            .read(categoriesRepositoryProvider)
            .add('A very long Category name that goes on and on');
        final tags = c.read(tagsRepositoryProvider);
        await c
            .read(entriesRepositoryProvider)
            .logExpense(
              title: 'Lunch',
              accountId: bank,
              amount: Money(8500, 'EGP'),
              categoryId: category,
              paidDate: CalendarDay(2026, 12, 12),
              debitCardId: visa,
              tagIds: {
                for (final n in ['reimbursable', 'family', 'subscriptions'])
                  await tags.add(n),
              },
            );
      });
      await pumpQirsh(
        tester,
        c,
        textScale: 1.3,
        phoneStorage: {'locale': locale},
      );
      await tester.tap(find.byTooltip(locale == 'en' ? 'Entries' : 'القيود'));
      await settle(tester);
      // The card comes before the Tags, so it is the Tags that are cut.
      final line = tester
          .widgetList<Text>(find.textContaining('••1234'))
          .single
          .data!;
      expect(line.indexOf('••1234') < line.indexOf('family'), isTrue);
      expect(tester.takeException(), isNull);
    });
  }
}
