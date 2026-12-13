import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry_item.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/features/entries/add_entry_screen.dart';
import 'package:qirsh/features/entries/edit_entry_screen.dart';
import 'package:qirsh/features/entries/entries_providers.dart';
import 'package:qirsh/features/inbox/inbox_providers.dart';
import 'package:qirsh/features/quick_entry/quick_entry.dart';
import 'package:qirsh/features/quick_entry/quick_entry_confirm_screen.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

// Title and Description on the screens (ADR 0027). Every pump is a 320x568
// phone; the Arabic ones run at text scale 1.3.

Future<ProviderContainer> start(
  WidgetTester tester, {
  required String locale,
  double scale = 1,
  Future<void> Function(ProviderContainer c)? seed,
}) async {
  final c = makeContainer();
  await tester.runAsync(() async {
    await c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP');
    await seed?.call(c);
  });
  await pumpQirsh(
    tester,
    c,
    textScale: scale,
    phoneStorage: {'locale': locale},
  );
  return c;
}

Future<List<EntryItem>> entries(
  WidgetTester tester,
  ProviderContainer c,
) async => (await tester.runAsync(() => latest(c, entryItemsProvider.future)))!;

Future<void> seedTwo(ProviderContainer c) async {
  final repo = c.read(entriesRepositoryProvider);
  final food = (await latest(c, categoriesProvider.future)).first.id;
  final wallet = AccountsRepository.cashWalletId('EGP');
  await repo.logExpense(
    title: 'Birthday cake',
    description: 'For Mona, from the bakery on Tahrir',
    accountId: wallet,
    amount: Money(30000, 'EGP'),
    categoryId: food,
    paidDate: CalendarDay(2026, 12, 12),
  );
  await repo.logExpense(
    title: 'Taxi',
    accountId: wallet,
    amount: Money(9000, 'EGP'),
    categoryId: food,
    paidDate: CalendarDay(2026, 12, 12),
  );
}

void main() {
  for (final (locale, scale, add, save, required_, tab) in [
    ('en', 1.0, 'Log Expense', 'Save', 'Enter a title', 'Entries'),
    ('ar', 1.3, 'تسجيل مصروف', 'حفظ', 'اكتب عنوانًا', 'القيود'),
  ]) {
    testWidgets('the Add form needs a Title, keeps a Description ($locale)', (
      tester,
    ) async {
      final c = await start(tester, locale: locale, scale: scale);
      await tester.tap(find.byTooltip(add));
      await settle(tester);
      if (locale == 'ar') expectRtl(tester, AddEntryScreen);
      await tester.enterText(find.byKey(const Key('amount')), '10');
      await tester.tap(find.text(save));
      await settle(tester);
      // Blocked, with a plain message, and nothing is saved.
      expect(find.text(required_), findsOneWidget);
      expect(await entries(tester, c), isEmpty);

      await tester.enterText(find.byKey(const Key('title')), '  Cake ');
      await tester.enterText(
        find.byKey(const Key('description')),
        'Line one\nline two',
      );
      await tester.tap(find.text(save));
      await settle(tester);
      final e = (await entries(tester, c)).single;
      expect(e.title, 'Cake');
      expect(e.description, 'Line one\nline two');
      expect(tester.takeException(), isNull);
      // The row shows the Title.
      await tester.tap(find.byTooltip(tab));
      await settle(tester);
      expect(find.text('Cake'), findsOneWidget);
    });
  }

  testWidgets('an Exchange left untitled is named by its kind, its Fee too', (
    tester,
  ) async {
    final c = await start(
      tester,
      locale: 'ar',
      scale: 1.3,
      seed: (c) async {
        await c.read(accountsRepositoryProvider).ensureCashWallet('USD');
      },
    );
    await tester.tap(find.byTooltip('تسجيل مصروف'));
    await settle(tester);
    await tester.ensureVisible(find.byKey(const Key('kind.exchange')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('kind.exchange')));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('amount')), '5000');
    await tester.ensureVisible(find.byKey(const Key('received')));
    await tester.enterText(find.byKey(const Key('received')), '100');
    await tester.enterText(find.byKey(const Key('fee')), '20');
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(tester);
    await tester.tap(find.text('حفظ'));
    await settle(tester);
    final titles = (await entries(tester, c)).map((e) => e.title).toSet();
    expect(titles, {'صرف', 'رسوم'});
  });

  for (final (locale, scale, label) in [
    ('en', 1.0, 'Title'),
    ('ar', 1.3, 'العنوان'),
  ]) {
    testWidgets('Edit shows both fields and an edit saves them ($locale)', (
      tester,
    ) async {
      final c = await start(
        tester,
        locale: locale,
        scale: scale,
        seed: seedTwo,
      );
      await tester.tap(find.byTooltip(locale == 'en' ? 'Entries' : 'القيود'));
      await settle(tester);
      // A small phone shows only the first rows above the navigation.
      await tester.enterText(find.byKey(const Key('search')), 'cake');
      await settle(tester);
      await tester.tap(find.text('Birthday cake'));
      await settle(tester);
      if (locale == 'ar') expectRtl(tester, EditEntryScreen);
      expect(find.text(label.toUpperCase()), findsOneWidget);
      expect(find.text('For Mona, from the bakery on Tahrir'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('title')), 'Cake for Mona');
      await tester.enterText(find.byKey(const Key('description')), '');
      FocusManager.instance.primaryFocus?.unfocus();
      await settle(tester);
      await tester.tap(find.byType(FilledButton));
      await settle(tester);
      final e = (await entries(
        tester,
        c,
      )).firstWhere((e) => e.title == 'Cake for Mona');
      expect(e.description, isNull);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Edit blocks an emptied Title', (tester) async {
    final c = await start(tester, locale: 'en', seed: seedTwo);
    await tester.tap(find.byTooltip('Entries'));
    await settle(tester);
    await tester.tap(find.text('Taxi'));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('title')), ' ');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('Enter a title'), findsOneWidget);
    expect((await entries(tester, c)).map((e) => e.title), contains('Taxi'));
  });

  testWidgets('search matches the Title and the Description', (tester) async {
    await start(tester, locale: 'en', seed: seedTwo);
    await tester.tap(find.byTooltip('Entries'));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('search')), 'taxi');
    await settle(tester);
    expect(find.text('Taxi'), findsOneWidget);
    expect(find.text('Birthday cake'), findsNothing);
    await tester.enterText(find.byKey(const Key('search')), 'bakery');
    await settle(tester);
    expect(find.text('Birthday cake'), findsOneWidget);
    expect(find.text('Taxi'), findsNothing);
  });

  for (final (locale, scale, line, want, save) in [
    ('en', 1.0, '85 coffee at Cafe Riche cash', 'coffee at Cafe Riche', 'Save'),
    ('ar', 1.3, '85 قهوة كاش', 'قهوة', 'حفظ'),
  ]) {
    testWidgets('quick entry confirm is titled by the typed words ($locale)', (
      tester,
    ) async {
      final c = await start(tester, locale: locale, scale: scale);
      await tester.enterText(find.byKey(const Key('quickEntryField')), line);
      await tester.testTextInput.receiveAction(TextInputAction.send);
      for (var i = 0; i < 3; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
      }
      await settle(tester);
      expect(find.byType(QuickEntryConfirmScreen), findsOneWidget);
      expect(find.text(want), findsOneWidget);
      await tester.tap(find.text(save));
      await settle(tester);
      expect((await entries(tester, c)).single.title, want);
    });
  }

  testWidgets('quick entry with no words is titled by its Category', (
    tester,
  ) async {
    final c = await start(tester, locale: 'en');
    await tester.enterText(find.byKey(const Key('quickEntryField')), '85 cash');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
    await settle(tester);
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect((await entries(tester, c)).single.title, 'Other');
  });

  test('an import is titled by the typed words, else its Category', () async {
    final c = makeContainer();
    await c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP');
    // Home keeps the parser's context alive in the app.
    c.listen(quickEntryContextProvider, (_, _) {});
    await latest(c, quickEntryContextProvider.future);
    final importer = c.read(textImporterProvider);
    expect(
      await importer.importText('85 coffee at Cafe Riche cash', (k) => 'T:$k'),
      ImportResult.added,
    );
    expect(
      await importer.importText('40 cash', (k) => 'T:$k'),
      ImportResult.added,
    );
    final pending = await latest(c, pendingEntriesProvider.future);
    final titles = pending.map((e) => e.title).toSet();
    expect(titles, contains('coffee at Cafe Riche'));
    // The Category's label, resolved through the caller's translator.
    expect(
      titles.difference({'coffee at Cafe Riche'}).single,
      'T:categoryName.other',
    );
  });

  testWidgets('an import titled by its Category is not a raw key in ar', (
    tester,
  ) async {
    final c = await start(tester, locale: 'ar', scale: 1.3);
    // Home keeps the parser's context alive; let its reads finish.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    final context = tester.element(find.byType(Scaffold).first);
    final done = c.read(textImporterProvider).importText('40 cash', context.tr);
    // The importer reads the database (real I/O): let it, and the screen, run.
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
    expect(await tester.runAsync(() => done), ImportResult.added);
    final pending = (await tester.runAsync(
      () => latest(c, pendingEntriesProvider.future),
    ))!;
    expect(pending.single.title, '\u0623\u062e\u0631\u0649');
    expect(pending.single.title, isNot(contains('categoryName')));
  });
}
