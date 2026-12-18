import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/widgets/pill_button.dart';
import 'package:qirsh/core/widgets/tag_chip.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/features/entries/entries_providers.dart';
import 'package:qirsh/features/entries/tag_sheet.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

/// The TAGS section of Add Expense and its TagSheet, in English (LTR) and
/// Arabic (RTL) at text scale 1.3 on a 320-wide phone.
void main() {
  for (final language in ['en', 'ar']) {
    group(language, () {
      late ProviderContainer c;
      late String work, trip, home;

      Future<void> open(WidgetTester tester) async {
        c = makeContainer();
        await tester.runAsync(() async {
          await c
              .read(settingsRepositoryProvider)
              .completeOnboarding(defaultCurrency: 'EGP');
          final cats = await latest(c, categoriesProvider.future);
          final pets = await c.read(categoriesRepositoryProvider).add('Pets');
          final tags = c.read(tagsRepositoryProvider);
          work = await tags.add('work');
          trip = await tags.add('trip');
          home = await tags.add('home');
          final repo = c.read(entriesRepositoryProvider);
          Future<void> log(String category, Set<String> t) => repo.logExpense(
            title: 'x',
            accountId: AccountsRepository.cashWalletId('EGP'),
            amount: Money(1000, 'EGP'),
            categoryId: category,
            paidDate: CalendarDay(2026, 12, 12),
            tagIds: t,
          );
          await log(cats.first.id, {work, trip});
          await log(cats.first.id, {work});
          await log(pets, {home});
        });
        await pumpQirsh(
          tester,
          c,
          textScale: 1.3,
          phoneStorage: {'locale': language},
        );
        await tester.tap(
          find.byTooltip(language == 'en' ? 'Log Expense' : 'تسجيل مصروف'),
        );
        await settle(tester);
      }

      Future<void> addChip(WidgetTester tester) async {
        await tester.ensureVisible(find.byKey(const Key('addTag')));
        await tester.pump();
      }

      testWidgets(
        'suggestions are the Category\'s top Tags and update with it',
        (tester) async {
          await open(tester);
          await addChip(tester);
          expect(find.widgetWithText(TagChip, 'work'), findsOneWidget);
          expect(find.widgetWithText(TagChip, 'trip'), findsOneWidget);
          expect(find.widgetWithText(TagChip, 'home'), findsNothing);
          await tester.ensureVisible(find.text('Pets'));
          await tester.tap(find.text('Pets'));
          await settle(tester);
          await addChip(tester);
          expect(find.widgetWithText(TagChip, 'home'), findsOneWidget);
          expect(find.widgetWithText(TagChip, 'work'), findsNothing);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'suggestion chips are 36 high, 8 apart, and do not overflow',
        (tester) async {
          await open(tester);
          await addChip(tester);
          final work = tester.getRect(find.widgetWithText(TagChip, 'work'));
          final trip = tester.getRect(find.widgetWithText(TagChip, 'trip'));
          expect(work.height, greaterThanOrEqualTo(36));
          expect(trip.height, greaterThanOrEqualTo(36));
          if (work.top == trip.top) {
            final (a, b) = work.left < trip.left ? (work, trip) : (trip, work);
            expect(b.left - a.right, 8);
          }
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets('a suggestion adds a chip, and the x removes it', (
        tester,
      ) async {
        await open(tester);
        await addChip(tester);
        await tester.tap(find.widgetWithText(TagChip, 'work'));
        await settle(tester);
        final picked = tester.widget<TagChip>(
          find.widgetWithText(TagChip, 'work'),
        );
        expect(picked.onRemove, isNotNull);
        expect(
          find.widgetWithText(TagChip, 'trip'),
          findsOneWidget,
          reason: 'trip is still suggested',
        );
        await tester.tap(
          find.descendant(
            of: find.widgetWithText(TagChip, 'work'),
            matching: find.byIcon(Icons.close),
          ),
        );
        await settle(tester);
        // Back to a suggestion: an outline chip with no x.
        expect(
          tester.widget<TagChip>(find.widgetWithText(TagChip, 'work')).outline,
          isTrue,
        );
      });

      Finder inSheet(Finder f) =>
          find.descendant(of: find.byType(TagSheet), matching: f);

      Future<void> openSheet(WidgetTester tester) async {
        await open(tester);
        await addChip(tester);
        await tester.tap(find.byKey(const Key('addTag')));
        await settle(tester);
        expect(find.byType(TagSheet), findsOneWidget);
      }

      testWidgets('the sheet searches, ticks and returns on Done', (
        tester,
      ) async {
        await openSheet(tester);
        expect(inSheet(find.text('work')), findsOneWidget);
        await tester.enterText(find.byKey(const Key('tagSearch')), 'tr');
        await tester.pump();
        expect(inSheet(find.text('trip')), findsOneWidget);
        // The match leads in its own card; the other Tags follow under All Tags.
        expect(
          tester.getTopLeft(inSheet(find.text('trip'))).dy,
          lessThan(tester.getTopLeft(inSheet(find.text('work'))).dy),
        );
        await tester.tap(inSheet(find.text('trip')));
        await tester.pump();
        await tester.tap(inSheet(find.byType(PillButton)));
        await settle(tester);
        expect(find.byType(TagSheet), findsNothing);
        expect(
          tester.widget<TagChip>(find.widgetWithText(TagChip, 'trip')).onRemove,
          isNotNull,
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('Create makes a Tag with the picked colour and ticks it', (
        tester,
      ) async {
        await openSheet(tester);
        await tester.enterText(find.byKey(const Key('tagSearch')), 'reimb');
        await tester.pump();
        const green = 0xFF3FA66B;
        await tester.tap(find.byKey(const Key('newTagColour$green')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('createTag')));
        await settle(tester);
        final tags = (await tester.runAsync(
          () => latest(c, tagsProvider.future),
        ))!;
        final made = tags.singleWhere((t) => t.name == 'reimb');
        expect(made.colour, green);
        expect(made.id, matches(RegExp(r'^[0-9a-f-]{36}$')));
        // Ticked, and the search is cleared so it is in the list.
        expect(inSheet(find.text('reimb')), findsOneWidget);
        await tester.tap(inSheet(find.byType(PillButton)));
        await settle(tester);
        expect(
          tester
              .widget<TagChip>(find.widgetWithText(TagChip, 'reimb'))
              .onRemove,
          isNotNull,
        );
        expect(tester.takeException(), isNull);
      });
    });
  }
}
