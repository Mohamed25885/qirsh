import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/widgets/action_sheet.dart';
import 'package:qirsh/core/widgets/qirsh_sheet.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/features/entries/edit_entry_screen.dart';
import 'package:qirsh/features/entries/entries_providers.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

void main() {
  for (final (language, entries) in [('en', 'Entries'), ('ar', 'القيود')]) {
    group(language, () {
      late ProviderContainer c;

      Future<void> open(WidgetTester tester) async {
        c = makeContainer();
        await tester.runAsync(() async {
          await c
              .read(settingsRepositoryProvider)
              .completeOnboarding(defaultCurrency: 'EGP');
          await c.read(accountsRepositoryProvider).cashWallet('EGP');
          final food = (await latest(c, categoriesProvider.future)).first.id;
          await c
              .read(entriesRepositoryProvider)
              .logExpense(
                title: 'Lunch',
                accountId: AccountsRepository.cashWalletId('EGP'),
                amount: Money(8500, 'EGP'),
                categoryId: food,
                paidDate: CalendarDay(2026, 12, 1),
              );
        });
        await pumpQirsh(
          tester,
          c,
          textScale: 1.3,
          phoneStorage: {'locale': language},
        );
        await tester.tap(find.byTooltip(entries));
        await settle(tester);
        // Under the totals and filters, off a small phone at this text size.
        await tester.dragUntilVisible(
          find.text('Lunch'),
          find.byType(CustomScrollView),
          const Offset(0, -100),
        );
        await tester.ensureVisible(find.text('Lunch'));
        await settle(tester);
        await tester.longPress(find.text('Lunch'));
        await settle(tester);
      }

      testWidgets('long-press opens the ActionSheet, Delete last', (
        tester,
      ) async {
        await open(tester);
        expect(find.byType(ActionSheet), findsOneWidget);
        final tops = [
          for (final a in EntryAction.values)
            tester.getTopLeft(find.byKey(Key('action:${a.name}'))).dy,
        ];
        expect(tops, [...tops]..sort());
      });

      testWidgets('the title isolates its parts: title, then the amount', (
        tester,
      ) async {
        await open(tester);
        final text = tester
            .widget<Text>(
              find.descendant(
                of: find.byType(QirshSheet),
                matching: find.textContaining('Lunch'),
              ),
            )
            .data!;
        expect(text, startsWith('\u2068Lunch\u2069 · \u2066EGP '));
        expect(text, endsWith('\u2069'));
        // The title sits first in reading order: at the start edge.
        final box = tester.getRect(find.text(text));
        final sheet = tester.getRect(find.byType(QirshSheet));
        expect(
          language == 'ar' ? sheet.right - box.right : box.left - sheet.left,
          lessThan(24),
        );
      });

      testWidgets('Edit opens the Entry', (tester) async {
        await open(tester);
        await tester.tap(find.byKey(const Key('action:edit')));
        await settle(tester);
        expect(find.byType(EditEntryScreen), findsOneWidget);
      });

      testWidgets('Duplicate adds an Entry paid today', (tester) async {
        await open(tester);
        await tester.tap(find.byKey(const Key('action:duplicate')));
        await settle(tester);
        expect(find.byType(ActionSheet), findsNothing);
        final items = await tester.runAsync(
          () => latest(c, entryItemsProvider.future),
        );
        expect(items, hasLength(2));
        expect(items!.first.paidDate, CalendarDay(2026, 12, 12));
        expect(find.text('Lunch'), findsWidgets);
      });

      testWidgets('Delete removes the Entry and offers Undo', (tester) async {
        await open(tester);
        await tester.tap(find.byKey(const Key('action:delete')));
        await settle(tester);
        expect(find.text('Lunch'), findsNothing);
        expect(find.byType(SnackBar), findsOneWidget);
      });
    });
  }
}
