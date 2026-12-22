import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/motion/motion.dart';
import 'package:qirsh/core/widgets/widgets.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/features/entries/entries_providers.dart';
import 'package:qirsh/features/entries/entries_screen.dart';
import 'package:qirsh/features/home/home_screen.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

/// The motion on the real screens, in English and Arabic at text scale 1.3,
/// and off under the system's Reduce motion.
void main() {
  for (final language in ['en', 'ar']) {
    final en = language == 'en';
    group(language, () {
      late ProviderContainer c;
      late String category;

      Future<String> log(WidgetTester tester, String title) => tester
          .runAsync(
            () => c
                .read(entriesRepositoryProvider)
                .logExpense(
                  title: title,
                  accountId: AccountsRepository.cashWalletId('EGP'),
                  amount: Money(8500, 'EGP'),
                  categoryId: category,
                  paidDate: CalendarDay(2026, 12, 12),
                ),
          )
          .then((id) => id!);

      Future<void> open(WidgetTester tester, {bool reduce = false}) async {
        c = makeContainer();
        await tester.runAsync(() async {
          await c
              .read(settingsRepositoryProvider)
              .completeOnboarding(defaultCurrency: 'EGP');
          category = (await latest(c, categoriesProvider.future)).first.id;
        });
        await log(tester, 'Lunch');
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            FakeAccessibilityFeatures(disableAnimations: reduce);
        await pumpQirsh(
          tester,
          c,
          textScale: 1.3,
          phoneStorage: {'locale': language},
        );
        await tester.tap(find.byTooltip(en ? 'Entries' : 'القيود'));
        await settle(tester);
      }

      Finder glow() => find.byWidgetPredicate(
        (w) => w.key is Key && '${w.key}'.contains('glow:'),
      );

      double alpha(WidgetTester tester) =>
          ((tester.widget<DecoratedBox>(glow()).decoration as BoxDecoration)
                  .color!)
              .a;

      Future<void> letStreamsRun(WidgetTester tester) async {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
      }

      testWidgets('a new Entry drops in and glows, then settles', (
        tester,
      ) async {
        await open(tester);
        // Room for both rows on a small phone.
        await tester.drag(
          find.byType(CustomScrollView),
          const Offset(0, -200),
        );
        await settle(tester);
        expect(glow(), findsNothing);
        await log(tester, 'Coffee');
        await letStreamsRun(tester);
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.text('Coffee'), findsOneWidget);
        expect(glow(), findsOneWidget);
        // Mid-drop the row is still moving; the glow is on.
        final start = alpha(tester);
        expect(start, greaterThan(0));
        await tester.pump(const Duration(milliseconds: 600));
        expect(alpha(tester), lessThan(start));
        await tester.pumpAndSettle();
        // Settled: the glow is gone and the row sits where a plain row does.
        expect(alpha(tester), 0);
        expect(find.text('Coffee'), findsOneWidget);
        expect(find.text('Lunch'), findsOneWidget);
        expect(
          tester.getTopLeft(find.text('Coffee')).dy,
          lessThan(tester.getTopLeft(find.text('Lunch')).dy),
        );
      });

      testWidgets('a deleted Entry slides out before the Undo snackbar', (
        tester,
      ) async {
        await open(tester);
        await tester.tap(find.text('Lunch'));
        await settle(tester);
        await tester.tap(find.byTooltip(en ? 'Delete' : 'حذف'));
        // The edit screen closes, the row slides toward the end, and the
        // snackbar waits for it.
        final leaving = find.byWidgetPredicate(
          (w) => w.key is ValueKey && '${w.key}'.contains('leaving:'),
        );
        double? first, last;
        for (var i = 0; i < 20; i++) {
          await tester.pump(const Duration(milliseconds: 50));
          if (leaving.evaluate().isEmpty) continue;
          final x = tester
              .getTopLeft(
                find.descendant(of: leaving, matching: find.text('Lunch')),
              )
              .dx;
          // The snackbar is not up when the row starts to leave.
          if (first == null) expect(find.byType(SnackBar), findsNothing);
          first ??= x;
          last = x;
        }
        expect(first, isNotNull, reason: 'the row slides out');
        // Toward the end: right in English, left in Arabic.
        expect(en ? last! > first! : last! < first!, isTrue);
        await tester.pumpAndSettle();
        expect(leaving, findsNothing);
        expect(find.text('Lunch'), findsNothing);
        expect(find.byType(SnackBar), findsOneWidget);
      });

      testWidgets('the Undo snackbar waits for the edit screen to close', (
        tester,
      ) async {
        await open(tester);
        await tester.tap(find.text('Lunch'));
        await settle(tester);
        await tester.tap(find.byTooltip(en ? 'Delete' : 'حذف'));
        // The row slides out under the closing screen (300 ms); the snackbar's
        // 250 ms starts after that.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(SnackBar), findsNothing);
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();
        expect(find.byType(SnackBar), findsOneWidget);
      });

      testWidgets('nothing moves under Reduce motion', (tester) async {
        await open(tester, reduce: true);
        await log(tester, 'Coffee');
        await letStreamsRun(tester);
        await tester.pump();
        expect(find.text('Coffee'), findsOneWidget);
        expect(glow(), findsNothing);
        await tester.tap(find.text('Coffee'));
        await settle(tester);
        await tester.tap(find.byTooltip(en ? 'Delete' : 'حذف'));
        await tester.pumpAndSettle();
        expect(find.text('Coffee'), findsNothing);
        expect(find.byType(SnackBar), findsOneWidget);
      });

      testWidgets('the nav pill slides and the tab content fades through', (
        tester,
      ) async {
        c = makeContainer();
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
        final pill = find.descendant(
          of: find.descendant(
            of: find.byType(FloatingNavBar),
            matching: find.byType(SlidingFill),
          ),
          matching: find.byType(DecoratedBox),
        );
        final from = tester.getRect(pill).left;
        await tester.tap(find.byTooltip(en ? 'Entries' : 'القيود'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));
        final mid = tester.getRect(pill).left;
        // Both tabs are in the tree while the content fades through.
        expect(find.byType(HomeScreen), findsOneWidget);
        await tester.pumpAndSettle();
        final to = tester.getRect(pill).left;
        expect(mid, isNot(from));
        expect(mid, isNot(to));
        expect(find.byType(HomeScreen), findsNothing);
        expect(find.byType(EntriesScreen), findsOneWidget);
        // Entries is the second slot: to the end of Home's, in either script.
        expect(en ? to > from : to < from, isTrue);
      });

      testWidgets('the nav pill and tabs change at once under Reduce motion', (
        tester,
      ) async {
        c = makeContainer();
        await tester.runAsync(
          () => c
              .read(settingsRepositoryProvider)
              .completeOnboarding(defaultCurrency: 'EGP'),
        );
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        await pumpQirsh(
          tester,
          c,
          textScale: 1.3,
          phoneStorage: {'locale': language},
        );
        final pill = find.descendant(
          of: find.descendant(
            of: find.byType(FloatingNavBar),
            matching: find.byType(SlidingFill),
          ),
          matching: find.byType(DecoratedBox),
        );
        final from = tester.getRect(pill).left;
        await tester.tap(find.byTooltip(en ? 'Entries' : 'القيود'));
        await tester.pump();
        await tester.pump();
        expect(find.byType(HomeScreen), findsNothing);
        expect(tester.getRect(pill).left, isNot(from));
      });
    });
  }
}
