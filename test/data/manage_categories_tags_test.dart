import 'package:drift/drift.dart' show InsertMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/categories_repository.dart';
import 'package:qirsh/data/database.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/data/tables.dart';
import 'package:qirsh/data/tags_repository.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry.dart' show EntryStatus, EntryType;
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/recurrence.dart';
import 'package:qirsh/domain/recurring_rule.dart';
import 'package:qirsh/features/entries/entries_providers.dart';

import '../helpers.dart';

void main() {
  late ProviderContainer c;
  late FakeClock clock;
  late String wallet;

  setUp(() async {
    clock = FakeClock();
    c = makeContainer(clock: clock);
    await c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP');
    wallet = AccountsRepository.cashWalletId('EGP');
  });

  AppDatabase db() => c.read(databaseProvider);
  CategoriesRepository cats() => c.read(categoriesRepositoryProvider);
  TagsRepository tags() => c.read(tagsRepositoryProvider);
  Future<List<Category>> allCats() => latest(c, categoriesProvider.future);
  Future<List<Tag>> allTags() => latest(c, tagsProvider.future);
  Future<Category> cat(String key) async =>
      (await allCats()).firstWhere((x) => x.builtIn == key);
  Future<Category> byId(String id) =>
      (db().select(db().categories)..where((x) => x.id.equals(id))).getSingle();
  Future<Tag> tagRow(String id) =>
      (db().select(db().tags)..where((x) => x.id.equals(id))).getSingle();
  Future<Entry> entryRow(String id) =>
      (db().select(db().entries)..where((x) => x.id.equals(id))).getSingle();
  Future<Set<String>> tagIdsOf(String entry) async => {
    for (final r in await (db().select(
      db().entryTags,
    )..where((t) => t.entryId.equals(entry))).get())
      r.tagId,
  };
  Future<String> expense(String category, {Set<String> tags = const {}}) => c
      .read(entriesRepositoryProvider)
      .logExpense(
        title: 'x',
        accountId: wallet,
        amount: Money(1000, 'EGP'),
        categoryId: category,
        paidDate: CalendarDay(2026, 12, 12),
        tagIds: tags,
      );
  void later() => clock.now = clock.now.add(const Duration(minutes: 1));

  group('Categories', () {
    test(
      'renaming a built-in Category keeps its id and its stamp moves on',
      () async {
        final food = await cat('food');
        later();
        await cats().update(food.id, name: '  Eating out ');
        final after = await byId(food.id);
        expect(after.id, food.id);
        expect(after.builtIn, 'food');
        expect(after.name, 'Eating out');
        expect(after.hlc.compareTo(food.hlc), greaterThan(0));
        expect(() => cats().update(food.id, name: '  '), throwsArgumentError);
      },
    );

    test('colour and icon are stored and stamped', () async {
      final other = await cat('other');
      await cats().update(other.id, colour: 0xFF4DB6AC, icon: 'dumbbell');
      final after = await byId(other.id);
      expect(after.colour, 0xFF4DB6AC);
      expect(after.icon, 'dumbbell');
      expect(after.hlc.compareTo(other.hlc), greaterThan(0));
      // Only the 12 swatches and the 24 icons are accepted.
      expect(
        () => cats().update(other.id, colour: 0xFFFF0000),
        throwsArgumentError,
      );
      expect(() => cats().update(other.id, icon: 'nope'), throwsArgumentError);
    });

    test(
      'reordering follows the new order and stamps only what moved',
      () async {
        final before = await allCats();
        final ids = [for (final x in before) x.id];
        // The first one goes to the end.
        final next = [...ids.skip(1), ids.first];
        later();
        await cats().reorder(next);
        expect([for (final x in await allCats()) x.id], next);
        final moved = await byId(ids[3]);
        expect(moved.sortOrder, 2);
        expect(moved.hlc.compareTo(before[3].hlc), greaterThan(0));
        // A new Category lands at the end.
        final pets = await cats().add('Pets');
        expect((await allCats()).last.id, pets);
        // Reordering to what it already is changes no stamp.
        final stamps = {for (final x in await allCats()) x.id: x.hlc};
        later();
        await cats().reorder([for (final x in await allCats()) x.id]);
        for (final x in await allCats()) {
          expect(x.hlc, stamps[x.id]);
        }
      },
    );

    test(
      'deleting moves its Entries, rules and counts, then hides it',
      () async {
        final food = await cat('food');
        final other = await cat('other');
        final a = await expense(food.id);
        final b = await expense(food.id);
        await c.read(entriesRepositoryProvider).delete(b);
        await c.read(categoryRulesRepositoryProvider).remember('pho', food.id);
        final stamp = (await entryRow(a)).hlc;
        expect((await cats().watchEntryCounts().first)[food.id], 1);
        later();
        await cats().delete(food.id, moveTo: other.id);
        // Both Entries, the recently deleted one too, now have Other.
        expect((await entryRow(a)).categoryId, other.id);
        expect((await entryRow(b)).categoryId, other.id);
        expect((await entryRow(a)).hlc.compareTo(stamp), greaterThan(0));
        expect(
          (await c
              .read(categoryRulesRepositoryProvider)
              .watchAll()
              .first)['pho'],
          other.id,
        );
        final gone = await byId(food.id);
        expect(gone.deleted, isTrue);
        expect(gone.hlc.compareTo(food.hlc), greaterThan(0));
        expect((await allCats()).any((x) => x.id == food.id), isFalse);
        expect((await cats().watchEntryCounts().first)[other.id], 1);
      },
    );

    test('a Pending Entry, a recently deleted Entry, a quick-entry rule and a '
        'Recurring Rule all move to the target', () async {
      final food = await cat('food');
      final other = await cat('other');
      final pending = await c
          .read(entriesRepositoryProvider)
          .logPendingExpense(
            title: 'x',
            accountId: wallet,
            amount: Money(1000, 'EGP'),
            categoryId: food.id,
            paidDate: CalendarDay(2026, 12, 12),
          );
      final binned = await expense(food.id);
      await c.read(entriesRepositoryProvider).delete(binned);
      await c.read(categoryRulesRepositoryProvider).remember('pho', food.id);
      final ruleId = await c
          .read(recurringRepositoryProvider)
          .add(
            RecurringRule.draft(
              kind: EntryType.expense,
              name: 'Rent',
              accountId: wallet,
              amount: Money(5000, 'EGP'),
              categoryId: food.id,
              recurrence: const Recurrence(RecurrenceUnit.months),
              start: CalendarDay(2026, 12, 1),
            ),
          );
      later();
      await cats().delete(food.id, moveTo: other.id);
      final p = await entryRow(pending);
      expect(p.status, EntryStatus.pending);
      expect(p.categoryId, other.id);
      expect((await entryRow(binned)).categoryId, other.id);
      expect((await entryRow(binned)).deleted, isTrue);
      expect(
        (await c.read(categoryRulesRepositoryProvider).watchAll().first)['pho'],
        other.id,
      );
      final rule = (await latest(
        c,
        recurringRulesProvider.future,
      )).firstWhere((r) => r.id == ruleId);
      expect(rule.categoryId, other.id);
    });

    test('no Entry is left without a Category', () async {
      final food = await cat('food');
      final other = await cat('other');
      // Not to itself, nor to a Category that is gone.
      expect(
        () => cats().delete(food.id, moveTo: food.id),
        throwsArgumentError,
      );
      await cats().delete(other.id, moveTo: food.id);
      expect(
        () => cats().delete(food.id, moveTo: other.id),
        throwsArgumentError,
      );
      expect(await allCats(), hasLength(11));
    });
  });

  group('Tags', () {
    test(
      'a new Tag gets a random UUID; the same name is the same Tag',
      () async {
        final a = await tags().add(' Work ');
        final b = await makeContainer()
            .read(tagsRepositoryProvider)
            .add('work');
        expect(a, matches(RegExp(r'^[0-9a-f-]{36}$')));
        expect(a, isNot(startsWith('tag/')));
        // Two phones that each add it get two Tags until they are merged.
        expect(b, isNot(a));
        expect(await tags().add('WORK'), a);
        expect((await allTags()).single.name, 'Work');
        expect(() => tags().add(' '), throwsArgumentError);
      },
    );

    test('an old `tag/<name>` id stays a valid Tag', () async {
      final old = stableId('tag/work');
      await db()
          .into(db().tags)
          .insert(TagsCompanion.insert(id: old, hlc: 'h', name: 'work'));
      expect((await allTags()).single.id, old);
      final e = await expense((await cat('food')).id, tags: {old});
      expect(await tagIdsOf(e), {old});
    });

    test('rename, recolour and reorder stamp the Tag', () async {
      final a = await tags().add('a');
      final b = await tags().add('b');
      final d = await tags().add('d');
      final before = await tagRow(a);
      later();
      await tags().update(a, name: 'Alpha', colour: 0xFF3FA66B);
      final after = await tagRow(a);
      expect(after.name, 'Alpha');
      expect(after.colour, 0xFF3FA66B);
      expect(after.hlc.compareTo(before.hlc), greaterThan(0));
      expect(() => tags().update(a, colour: 0xFFFF0000), throwsArgumentError);
      expect(() => tags().update(a, name: ' '), throwsArgumentError);
      expect([for (final t in await allTags()) t.id], [a, b, d]);
      later();
      await tags().reorder([d, a, b]);
      expect([for (final t in await allTags()) t.id], [d, a, b]);
      expect((await tagRow(d)).hlc.compareTo(before.hlc), greaterThan(0));
    });

    test('deleting a Tag takes it off its Entries, which stay', () async {
      final work = await tags().add('work');
      final trip = await tags().add('trip');
      final food = (await cat('food')).id;
      final e = await expense(food, tags: {work, trip});
      final stamp = (await entryRow(e)).hlc;
      expect((await tags().watchEntryCounts().first)[work], 1);
      later();
      await tags().delete(work);
      expect(await tagIdsOf(e), {trip});
      expect((await entryRow(e)).deleted, isFalse);
      expect((await entryRow(e)).hlc.compareTo(stamp), greaterThan(0));
      expect((await tagRow(work)).deleted, isTrue);
      expect([for (final t in await allTags()) t.id], [trip]);
    });

    test('merging moves the Entries onto one Tag', () async {
      final keep = await tags().add('work');
      // The same name, added on another phone before a Merge.
      const dupe = 'from-the-other-phone';
      await db()
          .into(db().tags)
          .insert(
            TagsCompanion.insert(id: dupe, hlc: 'h', name: 'Work'),
            mode: InsertMode.insertOrIgnore,
          );
      final food = (await cat('food')).id;
      final onlyDupe = await expense(food, tags: {dupe});
      final both = await expense(food, tags: {keep, dupe});
      final onlyKeep = await expense(food, tags: {keep});
      final stamp = (await entryRow(onlyDupe)).hlc;
      later();
      await tags().merge(keep: keep, remove: dupe);
      expect(await tagIdsOf(onlyDupe), {keep});
      expect(await tagIdsOf(both), {keep});
      expect(await tagIdsOf(onlyKeep), {keep});
      expect((await entryRow(onlyDupe)).hlc.compareTo(stamp), greaterThan(0));
      expect((await tagRow(dupe)).deleted, isTrue);
      expect([for (final t in await allTags()) t.id], [keep]);
      expect(() => tags().merge(keep: keep, remove: keep), throwsArgumentError);
    });

    test('Tags that share a name (any case) are found as duplicates', () {
      Tag t(String id, String name) => Tag(
        id: id,
        hlc: 'h',
        deleted: false,
        name: name,
        colour: null,
        sortOrder: 0,
      );
      final groups = duplicateTags([
        t('1', 'work'),
        t('2', 'Home'),
        t('3', ' Work'),
      ]);
      expect(groups, hasLength(1));
      expect(groups.single.map((x) => x.id), ['1', '3']);
      expect(duplicateTags([t('1', 'a'), t('2', 'b')]), isEmpty);
    });
  });

  group('Tag suggestions', () {
    test('rank Tags by how often they are used with the Category', () async {
      final food = (await cat('food')).id;
      final other = (await cat('transport')).id;
      final work = await tags().add('work');
      final trip = await tags().add('trip');
      final home = await tags().add('home');
      final gone = await tags().add('gone');
      await expense(food, tags: {work, trip});
      await expense(food, tags: {work});
      await expense(food, tags: {work, gone});
      await expense(food, tags: {trip});
      await expense(other, tags: {home});
      await expense(other, tags: {home});
      await expense(other, tags: {home});
      await tags().delete(gone);
      // A deleted Entry and a Pending one count for nothing.
      await c
          .read(entriesRepositoryProvider)
          .delete(await expense(food, tags: {home}));
      final pending = await c
          .read(entriesRepositoryProvider)
          .logPendingExpense(
            title: 'p',
            accountId: wallet,
            amount: Money(100, 'EGP'),
            categoryId: food,
            paidDate: CalendarDay(2026, 12, 12),
          );
      for (final t in [home, home, trip]) {
        // The same link twice is refused, so each goes on its own Entry.
        final e = await expense(food);
        await db()
            .into(db().entryTags)
            .insert(EntryTagsCompanion.insert(entryId: e, tagId: t));
        await c.read(entriesRepositoryProvider).delete(e);
      }
      await db()
          .into(db().entryTags)
          .insert(EntryTagsCompanion.insert(entryId: pending, tagId: home));
      expect(await tags().watchTopTagIds(food).first, [work, trip]);
      expect(await tags().watchTopTagIds(food, limit: 1).first, [work]);
      expect(await tags().watchTopTagIds(other).first, [home]);
    });
  });

  test('every change is a new stamp, never an old one reused', () async {
    final food = await cat('food');
    final stamps = <String>{food.hlc};
    for (final name in ['A', 'B', 'C']) {
      await cats().update(food.id, name: name);
      stamps.add((await byId(food.id)).hlc);
    }
    expect(stamps, hasLength(4));
    // Writing one field leaves the others as they were.
    await cats().update(food.id, icon: 'bus');
    final after = await byId(food.id);
    expect(after.name, 'C');
    expect(after.icon, 'bus');
  });
}
