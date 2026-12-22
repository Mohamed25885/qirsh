import 'dart:async';

import 'package:drift/drift.dart' show InsertMode, Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/motion/motion.dart';
import 'package:qirsh/core/theme.dart';
import 'package:qirsh/core/widgets/colour_swatch_picker.dart';
import 'package:qirsh/core/widgets/icon_picker.dart';
import 'package:qirsh/core/widgets/tag_chip.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/categories_repository.dart';
import 'package:qirsh/data/tags_repository.dart';
import 'package:qirsh/data/database.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/data/tables.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/features/entries/entries_providers.dart';
import 'package:qirsh/features/manage/edit_category_screen.dart';
import 'package:qirsh/features/manage/edit_tag_screen.dart';
import 'package:qirsh/features/manage/manage_categories_screen.dart';
import 'package:qirsh/features/manage/manage_tags_screen.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

/// The Categories and Tags manage screens, on a 320x568 phone, in English and
/// in Arabic at text scale 1.3. Overflow anywhere fails the test.
/// Lets database reads (real I/O) finish.
Future<void> drain(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }
  await settle(tester);
}

/// Repositories whose reorder never answers, as a slow database would not
/// yet: the screen must keep the order it was dropped in.
class _SlowCategories extends CategoriesRepository {
  _SlowCategories(super.db, super.hlc);
  @override
  Future<void> reorder(List<String> orderedIds) => Completer<void>().future;
}

class _SlowTags extends TagsRepository {
  _SlowTags(super.db, super.hlc);
  @override
  Future<void> reorder(List<String> orderedIds) => Completer<void>().future;
}

class _FailingCategories extends CategoriesRepository {
  _FailingCategories(super.db, super.hlc);
  @override
  Future<void> reorder(List<String> orderedIds) async =>
      throw StateError('disk full');
}

class _FailingTags extends TagsRepository {
  _FailingTags(super.db, super.hlc);
  @override
  Future<void> reorder(List<String> orderedIds) async =>
      throw StateError('disk full');
}

void main() {
  late ProviderContainer c;

  Future<void> start(
    WidgetTester tester, {
    bool arabic = false,
    double textScale = 1,
    Future<void> Function()? seed,
    List<Override> overrides = const [],
  }) async {
    c = makeContainer(
      clock: FakeClock()..now = DateTime(2026, 12, 12, 8),
      overrides: overrides,
    );
    await tester.runAsync(() async {
      await c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP');
      await seed?.call();
    });
    await pumpQirsh(
      tester,
      c,
      textScale: textScale,
      phoneStorage: {'locale': arabic ? 'ar' : 'en'},
    );
    await drain(tester);
  }

  /// Settings → Manage: [item] is `openCategories` or `openTags`.
  Future<void> openFromSettings(WidgetTester tester, String item) async {
    // Already in Settings when an earlier screen was left by popping once.
    final gear = find.byKey(const Key('openSettings'));
    if (gear.evaluate().isNotEmpty) {
      await tester.tap(gear);
      await drain(tester);
    }
    final row = find.byKey(
      Key(item == 'openCategories' ? 'settingsCategories' : 'settingsTags'),
    );
    await tester.scrollUntilVisible(row, 150);
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.tap(row);
    await drain(tester);
  }

  Future<void> tap(WidgetTester tester, Finder f) async {
    // A lazy list builds only what is near the screen.
    if (f.evaluate().isEmpty) await tester.scrollUntilVisible(f, 150);
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await drain(tester);
  }

  Future<T> db<T>(WidgetTester tester, Future<T> Function() f) =>
      tester.runAsync(f).then((v) => v as T);

  Future<List<Category>> categories(WidgetTester tester) =>
      db(tester, () => latest(c, categoriesProvider.future));
  Future<List<Tag>> tags(WidgetTester tester) =>
      db(tester, () => latest(c, tagsProvider.future));

  Future<String> addExpense(String category, {Set<String> tags = const {}}) => c
      .read(entriesRepositoryProvider)
      .logExpense(
        title: 'Lunch',
        accountId: AccountsRepository.cashWalletId('EGP'),
        amount: Money(1000, 'EGP'),
        categoryId: category,
        paidDate: CalendarDay(2026, 12, 12),
        tagIds: tags,
      );

  /// Long-presses the first handle and checks the lifted row: 1.02, a primary
  /// outline, no shadow, reached within [Motion.lift].
  Future<void> expectLiftedRow(WidgetTester tester) async {
    final gesture = await tester.startGesture(
      tester.getCenter(find.byIcon(Icons.drag_handle).first),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await gesture.moveBy(const Offset(0, 20));
    // The first frame starts the lift's clock; the next one runs it.
    await tester.pump();
    // The lift takes 150 ms (the drag's clock runs 250).
    await tester.pump(Motion.lift + const Duration(milliseconds: 10));
    final lifted = find.byWidgetPredicate(
      (w) =>
          w is DecoratedBox &&
          w.position == DecorationPosition.foreground &&
          (w.decoration as BoxDecoration).border != null,
    );
    expect(lifted, findsOneWidget);
    final border =
        (tester.widget<DecoratedBox>(lifted).decoration as BoxDecoration)
            .border!;
    expect(
      (border as Border).top.color,
      Theme.of(tester.element(lifted)).colorScheme.primary,
    );
    // Some ScaleTransition above the row (the sheet's own, say) may sit at
    // 1; the lifted row's is at 1.02.
    final scales = tester
        .widgetList<ScaleTransition>(
          find.ancestor(of: lifted, matching: find.byType(ScaleTransition)),
        )
        .map((t) => t.scale.value);
    expect(scales, contains(closeTo(1.02, 0.001)));
    // No elevation: the lifted row casts no shadow.
    expect(
      find.ancestor(of: lifted, matching: find.byType(PhysicalModel)),
      findsNothing,
    );
    await gesture.up();
    await drain(tester);
    expect(lifted, findsNothing);
  }

  /// Drags the first row's handle down by [dy], lets go and watches [label]'s
  /// row settle frame by frame, before the database has answered (it never
  /// does in these frames). The row must travel smoothly, with no jump, and
  /// stay in the place it was dropped.
  Future<void> expectDropSettles(
    WidgetTester tester,
    String label,
    double dy,
  ) async {
    final text = find.text(label);
    final startY = tester.getTopLeft(text).dy;
    final gesture = await tester.startGesture(
      tester.getCenter(find.byIcon(Icons.drag_handle).first),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await gesture.moveBy(Offset(0, dy / 2));
    await tester.pump();
    await gesture.moveBy(Offset(0, dy / 2));
    await tester.pump(const Duration(milliseconds: 300));
    final heldY = tester.getTopLeft(text).dy;
    final outline = find.byWidgetPredicate(
      (w) =>
          w is DecoratedBox &&
          w.position == DecorationPosition.foreground &&
          (w.decoration as BoxDecoration).border != null,
    );
    double outlineAlpha() =>
        ((tester.widget<DecoratedBox>(outline).decoration as BoxDecoration)
                    .border!
                as Border)
            .top
            .color
            .a;
    expect(outlineAlpha(), 1);
    await gesture.up();
    final track = <double>[heldY];
    final alphas = <double>[];
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      track.add(tester.getTopLeft(text).dy);
      if (outline.evaluate().isNotEmpty) alphas.add(outlineAlpha());
    }
    // The outline fades out over the settle instead of vanishing at the end.
    expect(alphas.any((a) => a > 0.05 && a < 0.95), isTrue, reason: '$alphas');
    // Moving down: never back up, and no frame moves more than a row (the
    // drop is one drag-clock of travel, a few pixels a frame).
    for (var i = 1; i < track.length; i++) {
      expect(track[i], greaterThanOrEqualTo(track[i - 1] - 0.5), reason: '$i');
      expect(track[i] - track[i - 1], lessThan(40), reason: '$i');
    }
    // It ends below where it began, in its slot, and is still there once
    // everything has settled.
    expect(track.last, greaterThan(startY + 20));
    expect(track.last, closeTo(track[track.length - 5], 0.5));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.getTopLeft(text).dy, closeTo(track.last, 0.5));
  }

  group('Categories', () {
    testWidgets('lists every Category, built-in ones too, with its look', (
      tester,
    ) async {
      await start(tester);
      await openFromSettings(tester, 'openCategories');
      expect(find.byType(ManageCategoriesScreen), findsOneWidget);
      expect(find.text('Food'), findsOneWidget);
      expect(find.textContaining('Built-in'), findsWidgets);
      expect(find.textContaining('No Entries'), findsWidgets);
      expect(find.byIcon(Icons.drag_handle), findsWidgets);
      expect(find.byKey(const Key('addCategory')), findsOneWidget);
      // Food shows its default cup in its default colour.
      expect(find.byIcon(categoryIcons['cup']!), findsOneWidget);
    });

    testWidgets('dragging a handle reorders the Add Expense grid', (
      tester,
    ) async {
      await start(tester);
      await openFromSettings(tester, 'openCategories');
      final before = await categories(tester);
      final row = tester.getSize(find.text('Food')).height;
      expect(row, greaterThan(0));
      await tester.drag(
        find.byIcon(Icons.drag_handle).first,
        const Offset(0, 130),
      );
      await drain(tester);
      final after = await categories(tester);
      expect(after.first.id, isNot(before.first.id));
      expect(after.map((x) => x.id).toSet(), before.map((x) => x.id).toSet());
      expect(after.any((x) => x.builtIn == 'food'), isTrue);
      // Food moved down, past at least one other Category.
      expect(after.indexWhere((x) => x.builtIn == 'food'), greaterThan(0));
      // Every moved Category was stamped anew.
      expect(after.first.hlc.compareTo(before.first.hlc), greaterThan(0));
    });

    testWidgets('a Category reorder that fails puts the order back and says '
        'so', (tester) async {
      await start(
        tester,
        overrides: [
          categoriesRepositoryProvider.overrideWith(
            (ref) => _FailingCategories(
              ref.watch(databaseProvider),
              ref.watch(hlcClockProvider),
            ),
          ),
        ],
      );
      await openFromSettings(tester, 'openCategories');
      final before = tester.getTopLeft(find.text('Food')).dy;
      await tester.drag(
        find.byIcon(Icons.drag_handle).first,
        const Offset(0, 130),
      );
      await drain(tester);
      expect(tester.getTopLeft(find.text('Food')).dy, closeTo(before, 0.5));
      expect(find.text("Couldn't save. Please try again."), findsOneWidget);
    });

    testWidgets('a Category order saved elsewhere beats the dropped one', (
      tester,
    ) async {
      await start(
        tester,
        overrides: [
          categoriesRepositoryProvider.overrideWith(
            (ref) => _SlowCategories(
              ref.watch(databaseProvider),
              ref.watch(hlcClockProvider),
            ),
          ),
        ],
      );
      await openFromSettings(tester, 'openCategories');
      await tester.drag(
        find.byIcon(Icons.drag_handle).first,
        const Offset(0, 130),
      );
      await drain(tester);
      final all = await categories(tester);
      await db(
        tester,
        () => CategoriesRepository(
          c.read(databaseProvider),
          c.read(hlcClockProvider),
        ).reorder([for (final x in all.reversed) x.id]),
      );
      await drain(tester);
      // The last Category is now first (the first row sits at 220).
      expect(tester.getTopLeft(find.text('Other')).dy, closeTo(220, 1));
    });

    testWidgets('a dropped row settles in its new place with no jump', (
      tester,
    ) async {
      await start(
        tester,
        overrides: [
          categoriesRepositoryProvider.overrideWith(
            (ref) => _SlowCategories(
              ref.watch(databaseProvider),
              ref.watch(hlcClockProvider),
            ),
          ),
        ],
      );
      await openFromSettings(tester, 'openCategories');
      await expectDropSettles(tester, 'Food', 130);
    });

    testWidgets(
      'a lifted row scales to 1.02 with a primary outline, no shadow',
      (tester) async {
        await start(tester);
        await openFromSettings(tester, 'openCategories');
        await expectLiftedRow(tester);
      },
    );

    testWidgets('Edit Category renames a built-in one, which keeps its id', (
      tester,
    ) async {
      await start(tester);
      await openFromSettings(tester, 'openCategories');
      await tap(tester, find.text('Food'));
      expect(find.byType(EditCategoryScreen), findsOneWidget);
      // The built-in name shows until it is renamed; the bin is there.
      expect(
        tester
            .widget<TextFormField>(find.byKey(const Key('categoryName')))
            .controller!
            .text,
        'Food',
      );
      expect(find.byKey(const Key('deleteCategory')), findsOneWidget);
      expect(find.byType(ColourSwatchPicker), findsOneWidget);
      expect(find.byType(IconPicker), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('categoryName')),
        'Eating out',
      );
      await tap(tester, find.byIcon(categoryIcons['dumbbell']!));
      await tap(tester, find.byType(GestureDetector).at(2));
      await tap(tester, find.byKey(const Key('saveCategory')));
      final food = (await categories(tester))
          .firstWhere((x) => x.builtIn == 'food');
      expect(food.name, 'Eating out');
      expect(food.icon, 'dumbbell');
      expect(food.colour, swatchColourValues[2]);
      expect(find.byType(ManageCategoriesScreen), findsOneWidget);
      expect(find.text('Eating out'), findsOneWidget);
    });

    testWidgets('saving nothing changed writes nothing', (tester) async {
      await start(tester);
      final before = (await categories(tester)).first;
      await openFromSettings(tester, 'openCategories');
      await tap(tester, find.text('Food'));
      await tap(tester, find.byKey(const Key('saveCategory')));
      final after = (await categories(tester)).first;
      expect(after.hlc, before.hlc);
      expect(after.name, isNull);
    });

    testWidgets('a name is required', (tester) async {
      await start(tester);
      await openFromSettings(tester, 'openCategories');
      await tap(tester, find.byKey(const Key('addCategory')));
      await tap(tester, find.byKey(const Key('saveCategory')));
      expect(find.text('Enter a name'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('categoryName')), 'Gym');
      await tap(tester, find.byKey(const Key('saveCategory')));
      expect((await categories(tester)).last.name, 'Gym');
    });

    testWidgets('deleting asks where the Entries move, Other first', (
      tester,
    ) async {
      late String gym, other;
      await start(
        tester,
        seed: () async {
          gym = await c.read(categoriesRepositoryProvider).add('Gym');
          other = stableId('category/other');
          await addExpense(gym);
        },
      );
      await openFromSettings(tester, 'openCategories');
      await tester.scrollUntilVisible(find.textContaining('1 Entry'), 150);
      expect(find.textContaining('1 Entry'), findsOneWidget);
      await tap(tester, find.text('Gym'));
      await tap(tester, find.byKey(const Key('deleteCategory')));
      expect(find.text('Delete Gym?'), findsOneWidget);
      expect(find.text("Gym's Category Limit is removed too."), findsOneWidget);
      // Other is preselected.
      expect(
        find.descendant(
          of: find.byKey(const Key('moveTarget')),
          matching: find.text('Other'),
        ),
        findsOneWidget,
      );
      // The button is amber, never red.
      final button = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Delete and move 1 Entry'),
      );
      expect(
        button.style!.backgroundColor!.resolve({}),
        qirshTheme(Brightness.dark).colorScheme.errorContainer,
      );
      // Cancel changes nothing.
      await tap(tester, find.text('Cancel'));
      expect((await categories(tester)).any((x) => x.name == 'Gym'), isTrue);
      await tap(tester, find.byKey(const Key('deleteCategory')));
      await tap(tester, find.text('Delete and move 1 Entry'));
      final left = await categories(tester);
      expect(left.any((x) => x.id == gym), isFalse);
      final entries = await db(
        tester,
        () => c.read(entriesRepositoryProvider).watchEntries().first,
      );
      expect(entries.single.categoryId, other);
      expect(find.byType(ManageCategoriesScreen), findsOneWidget);
    });

    testWidgets('the last Category keeps a disabled bin that says why', (
      tester,
    ) async {
      await start(
        tester,
        seed: () async {
          final repo = c.read(categoriesRepositoryProvider);
          final all = await latest(c, categoriesProvider.future);
          final other = stableId('category/other');
          for (final x in all.where((x) => x.id != other)) {
            await repo.delete(x.id, moveTo: other);
          }
        },
      );
      await openFromSettings(tester, 'openCategories');
      await tap(tester, find.text('Other'));
      final bin = tester.widget<IconButton>(
        find.descendant(
          of: find.byKey(const Key('deleteCategory')),
          matching: find.byType(IconButton),
        ),
      );
      expect(bin.onPressed, isNull);
      expect(bin.tooltip, 'Qirsh needs at least one Category');
    });

    testWidgets('the sheet offers Other and the two most used Categories', (
      tester,
    ) async {
      await start(
        tester,
        seed: () async {
          final gym = await c.read(categoriesRepositoryProvider).add('Gym');
          await addExpense(gym);
          for (final (key, n) in [
            ('health', 2),
            ('groceries', 3),
            ('fees', 1),
          ]) {
            for (var i = 0; i < n; i++) {
              await addExpense(stableId('category/$key'));
            }
          }
        },
      );
      await openFromSettings(tester, 'openCategories');
      await tap(tester, find.text('Gym'));
      await tap(tester, find.byKey(const Key('deleteCategory')));
      final labels = [
        for (final chip in tester.widgetList<FilterChip>(
          find.byType(FilterChip),
        ))
          (chip.label as Text).data,
      ];
      expect(labels, ['Other', 'Groceries', 'Health']);
      expect(find.byKey(const Key('chooseTarget')), findsOneWidget);
    });

    testWidgets('the Entries can move to another Category', (tester) async {
      late String gym;
      await start(
        tester,
        seed: () async {
          gym = await c.read(categoriesRepositoryProvider).add('Gym');
          await addExpense(gym);
        },
      );
      await openFromSettings(tester, 'openCategories');
      await tap(tester, find.text('Gym'));
      await tap(tester, find.byKey(const Key('deleteCategory')));
      await tap(tester, find.byKey(const Key('chooseTarget')));
      await tap(tester, find.text('Transport'));
      await tap(tester, find.text('Delete and move 1 Entry'));
      final transport = (await categories(tester))
          .firstWhere((x) => x.builtIn == 'transport');
      final entries = await db(
        tester,
        () => c.read(entriesRepositoryProvider).watchEntries().first,
      );
      expect(entries.single.categoryId, transport.id);
    });

    testWidgets('the Add Expense grid follows the new name and order', (
      tester,
    ) async {
      await start(tester);
      final all = await categories(tester);
      final food = all.firstWhere((x) => x.builtIn == 'food');
      final ids = [for (final x in all) x.id];
      final repo = c.read(categoriesRepositoryProvider);
      await db(tester, () => repo.update(food.id, name: 'Eating out'));
      await db(tester, () => repo.reorder([...ids.skip(1), ids.first]));
      await drain(tester);
      await openAddExpense(tester);
      expect(find.text('Eating out'), findsOneWidget);
      expect(find.text('Food'), findsNothing);
      final eating = tester.getTopLeft(find.text('Eating out'));
      final groceries = tester.getTopLeft(find.text('Groceries'));
      // Last in the order, so below Groceries.
      expect(eating.dy, greaterThan(groceries.dy));
    });
  });

  group('Tags', () {
    late String work, trip;
    Future<void> seedTags() async {
      final repo = c.read(tagsRepositoryProvider);
      work = await repo.add('work');
      trip = await repo.add('trip');
      final food = (await latest(c, categoriesProvider.future)).first.id;
      await addExpense(food, tags: {work, trip});
      await addExpense(food, tags: {work});
    }

    testWidgets('a Tag reorder that fails puts the order back and says so', (
      tester,
    ) async {
      await start(
        tester,
        seed: seedTags,
        overrides: [
          tagsRepositoryProvider.overrideWith(
            (ref) => _FailingTags(
              ref.watch(databaseProvider),
              ref.watch(hlcClockProvider),
            ),
          ),
        ],
      );
      await openFromSettings(tester, 'openTags');
      final before = tester.getTopLeft(find.text('work')).dy;
      await tester.drag(
        find.byIcon(Icons.drag_handle).first,
        const Offset(0, 160),
      );
      await drain(tester);
      expect(tester.getTopLeft(find.text('work')).dy, closeTo(before, 0.5));
      expect(find.text("Couldn't save. Please try again."), findsOneWidget);
    });

    testWidgets('a Tag order saved elsewhere beats the dropped one', (
      tester,
    ) async {
      await start(
        tester,
        seed: seedTags,
        overrides: [
          tagsRepositoryProvider.overrideWith(
            (ref) => _SlowTags(
              ref.watch(databaseProvider),
              ref.watch(hlcClockProvider),
            ),
          ),
        ],
      );
      await openFromSettings(tester, 'openTags');
      await tester.drag(
        find.byIcon(Icons.drag_handle).first,
        const Offset(0, 160),
      );
      await drain(tester);
      final all = await tags(tester);
      await db(
        tester,
        () => TagsRepository(
          c.read(databaseProvider),
          c.read(hlcClockProvider),
        ).reorder([for (final t in all.reversed) t.id]),
      );
      await drain(tester);
      expect(
        tester.getTopLeft(find.text('trip')).dy,
        lessThan(tester.getTopLeft(find.text('work')).dy),
      );
    });

    testWidgets('a dropped Tag settles in its new place with no jump', (
      tester,
    ) async {
      await start(
        tester,
        seed: seedTags,
        overrides: [
          tagsRepositoryProvider.overrideWith(
            (ref) => _SlowTags(
              ref.watch(databaseProvider),
              ref.watch(hlcClockProvider),
            ),
          ),
        ],
      );
      await openFromSettings(tester, 'openTags');
      await expectDropSettles(tester, 'work', 60);
    });

    testWidgets('lists coloured chips with counts and handles', (tester) async {
      await start(tester, seed: seedTags);
      await openFromSettings(tester, 'openTags');
      expect(find.byType(ManageTagsScreen), findsOneWidget);
      expect(find.byType(TagChip), findsNWidgets(2));
      expect(find.text('2 Entries'), findsOneWidget);
      expect(find.text('1 Entry'), findsOneWidget);
      expect(find.byIcon(Icons.drag_handle), findsNWidgets(2));
      expect(find.byKey(const Key('addTag')), findsOneWidget);
      expect(find.byKey(const Key('mergeTags')), findsNothing);
    });

    testWidgets('a lifted Tag scales to 1.02 with a primary outline', (
      tester,
    ) async {
      await start(tester, seed: seedTags);
      await openFromSettings(tester, 'openTags');
      await expectLiftedRow(tester);
    });

    testWidgets('dragging a handle reorders the Tags', (tester) async {
      await start(tester, seed: seedTags);
      await openFromSettings(tester, 'openTags');
      await tester.drag(
        find.byIcon(Icons.drag_handle).first,
        const Offset(0, 140),
      );
      await drain(tester);
      expect([for (final t in await tags(tester)) t.id], [trip, work]);
    });

    testWidgets(
      'two Tags with one name show a Merge banner; Merge joins them',
      (tester) async {
        late String keep;
        await start(
          tester,
          seed: () async {
            await seedTags();
            keep = work;
            // The same name from another phone.
            await c
                .read(databaseProvider)
                .into(c.read(databaseProvider).tags)
                .insert(
                  TagsCompanion.insert(
                    id: 'other-phone',
                    hlc: 'h',
                    name: 'Work',
                    sortOrder: const Value(5),
                  ),
                );
            await c
                .read(databaseProvider)
                .into(c.read(databaseProvider).entryTags)
                .insert(
                  EntryTagsCompanion.insert(
                    entryId:
                        (await c
                                .read(entriesRepositoryProvider)
                                .watchEntries()
                                .first)
                            .first
                            .id,
                    tagId: 'other-phone',
                  ),
                  mode: InsertMode.insertOrIgnore,
                );
          },
        );
        await openFromSettings(tester, 'openTags');
        expect(find.text('“work” is here twice'), findsOneWidget);
        await tap(tester, find.byKey(const Key('mergeTags')));
        expect(find.byKey(const Key('mergeTags')), findsNothing);
        final left = await tags(tester);
        expect(left.map((t) => t.id), containsAll([keep, trip]));
        expect(left.any((t) => t.id == 'other-phone'), isFalse);
      },
    );

    testWidgets('Edit Tag has a name and a colour and no icon', (tester) async {
      await start(tester, seed: seedTags);
      await openFromSettings(tester, 'openTags');
      await tap(tester, find.text('work'));
      expect(find.byType(EditTagScreen), findsOneWidget);
      expect(find.byType(ColourSwatchPicker), findsOneWidget);
      expect(find.byType(IconPicker), findsNothing);
      expect(find.text('See its 2 Entries'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('tagName')), 'job');
      await tap(tester, find.byType(GestureDetector).at(5));
      await tap(tester, find.byKey(const Key('saveTag')));
      final saved = (await tags(tester)).firstWhere((t) => t.id == work);
      expect(saved.name, 'job');
      expect(saved.colour, swatchColourValues[5]);
      expect(find.byType(ManageTagsScreen), findsOneWidget);
    });

    testWidgets('deleting a Tag takes it off its Entries, which stay', (
      tester,
    ) async {
      await start(tester, seed: seedTags);
      await openFromSettings(tester, 'openTags');
      await tap(tester, find.text('work'));
      await tap(tester, find.byKey(const Key('deleteTag')));
      expect(find.text('Delete work?'), findsOneWidget);
      await tap(tester, find.widgetWithText(FilledButton, 'Delete'));
      expect((await tags(tester)).map((t) => t.id), [trip]);
      final entries = await db(
        tester,
        () => c.read(entriesRepositoryProvider).watchEntries().first,
      );
      expect(entries, hasLength(2));
      expect(entries.every((e) => !e.tagIds.contains(work)), isTrue);
    });

    testWidgets('See its Entries opens the Entries filtered by the Tag', (
      tester,
    ) async {
      await start(tester, seed: seedTags);
      // The Entries tab was left on an empty day, with a search.
      c.read(entriesQueryProvider.notifier)
        ..setText('zzz')
        ..openMonth(CalendarDay(2026, 12, 1))
        ..toggleDay(CalendarDay(2026, 12, 7));
      await openFromSettings(tester, 'openTags');
      await tap(tester, find.text('trip'));
      await tap(tester, find.byKey(const Key('seeEntries')));
      expect(c.read(entriesQueryProvider).filter.tagId, trip);
      expect(find.text('Lunch'), findsOneWidget);
    });
  });

  for (final (name, textScale) in [('ar', 1.3), ('ar', 1.0)]) {
    testWidgets('every manage screen is right-to-left without overflow '
        '($name, text scale $textScale)', (tester) async {
      late String gym;
      await start(
        tester,
        arabic: true,
        textScale: textScale,
        seed: () async {
          gym = await c.read(categoriesRepositoryProvider).add('صالة رياضية');
          await addExpense(gym);
          final repo = c.read(tagsRepositoryProvider);
          await repo.add('عمل');
          await repo.add('رحلة طويلة جدًا بحيث لا تكفي الشاشة الصغيرة لعرضها');
          await c
              .read(databaseProvider)
              .into(c.read(databaseProvider).tags)
              .insert(TagsCompanion.insert(id: 'x', hlc: 'h', name: 'عمل'));
        },
      );
      await openFromSettings(tester, 'openCategories');
      expectRtl(tester, ManageCategoriesScreen);
      expect(find.textContaining('مدمجة'), findsWidgets);
      await tap(tester, find.text('صالة رياضية'));
      expectRtl(tester, EditCategoryScreen);
      await tap(tester, find.byKey(const Key('deleteCategory')));
      expect(find.text('حذف صالة رياضية؟'), findsOneWidget);
      expect(find.byKey(const Key('chooseTarget')), findsOneWidget);
      await tap(tester, find.text('إلغاء'));
      Navigator.of(tester.element(find.byType(EditCategoryScreen))).pop();
      await drain(tester);
      Navigator.of(tester.element(find.byType(ManageCategoriesScreen))).pop();
      await drain(tester);
      await openFromSettings(tester, 'openTags');
      expectRtl(tester, ManageTagsScreen);
      expect(find.byKey(const Key('mergeTags')), findsOneWidget);
      await tap(tester, find.text('عمل').first);
      expectRtl(tester, EditTagScreen);
    });
  }
}
