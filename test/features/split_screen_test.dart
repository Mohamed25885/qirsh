import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/contact_picker.dart';
import 'package:qirsh/core/share_text.dart';
import 'package:qirsh/core/widgets/person.dart';
import 'package:qirsh/core/widgets/pill_button.dart';
import 'package:qirsh/core/widgets/widgets.dart';
import 'package:qirsh/data/database.dart' show Entry;
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/bill_split.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry.dart';
import 'package:qirsh/domain/receipt_rules.dart';
import 'package:qirsh/features/entries/entries_providers.dart';
import 'package:qirsh/features/inbox/inbox_screen.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

String said(WidgetTester tester, Finder finder) => tester
    .widgetList<Text>(find.descendant(of: finder, matching: find.byType(Text)))
    .map((t) => t.data ?? t.textSpan!.toPlainText())
    .join(' ')
    .replaceAll(RegExp('[\u200e\u200f\u2066-\u2069]'), '');

/// The chip of [name] whose key starts with [prefix]; the rest is an id.
Finder chip(String prefix, String name) => find.byWidgetPredicate(
  (w) =>
      w is PersonChip &&
      w.name == name &&
      w.key is ValueKey<String> &&
      (w.key! as ValueKey<String>).value.startsWith('$prefix.'),
);

void main() {
  final shared = <String>[];
  var shareFails = false;
  setUp(() {
    shared.clear();
    shareFails = false;
  });

  Future<ProviderContainer> phone(
    WidgetTester tester, {
    bool arabic = false,
    BillSplit? draft,
    List<String> people = const [],
  }) async {
    final c = makeContainer(
      clock: FakeClock()..now = DateTime.utc(2026, 12, 22, 9),
      overrides: [
        contactPickerProvider.overrideWithValue(() async => 'Mona'),
        shareTextProvider.overrideWithValue((text, {from}) async {
          expect(from!.isEmpty, isFalse, reason: 'an iPad opens it from there');
          if (shareFails) throw Exception('no share sheet');
          shared.add(
            text.replaceAll(RegExp('[\u200e\u200f\u2066-\u2069]'), ''),
          );
        }),
      ],
    );
    await tester.runAsync(() async {
      await c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP');
      for (final name in people) {
        await c.read(peopleRepositoryProvider).named(name);
      }
      if (draft != null) await c.read(billDraftRepositoryProvider).save(draft);
    });
    await pumpQirsh(
      tester,
      c,
      textScale: 1.3,
      phoneStorage: arabic ? {'locale': 'ar'} : const {},
    );
    return c;
  }

  Future<void> see(WidgetTester tester, Finder finder) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(tester);
    await tester.ensureVisible(finder);
    await settle(tester);
  }

  Future<void> tap(WidgetTester tester, String key) async {
    await see(tester, find.byKey(Key(key)));
    await tester.tap(find.byKey(Key(key)));
    await settle(tester);
  }

  Future<void> tapChip(WidgetTester tester, String prefix, String name) async {
    await see(tester, chip(prefix, name));
    await tester.tap(chip(prefix, name));
    await settle(tester);
  }

  Future<void> type(WidgetTester tester, String key, String text) async {
    await see(tester, find.byKey(Key(key)));
    await tester.enterText(find.byKey(Key(key)), text);
    await settle(tester);
  }

  Future<void> openMenu(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('quickEntryAdd')));
    await settle(tester);
    await tap(tester, 'addMenu.split');
  }

  bool enabled(WidgetTester tester, String key) =>
      tester.widget<PillButton>(find.byKey(Key(key))).onPressed != null;

  Future<void> addDish(
    WidgetTester tester,
    String name,
    String price,
    List<String> eaters, {
    required int index,
    String count = '1',
  }) async {
    await tap(tester, 'addDish');
    await type(tester, 'dishName', name);
    await type(tester, 'dishCount', count);
    expect(enabled(tester, 'saveDish'), isFalse);
    await type(tester, 'dishPrice', price);
    await tap(tester, 'saveDish');
    for (final e in eaters) {
      await tapChip(tester, 'ate.$index', e);
    }
  }

  for (final arabic in [false, true]) {
    testWidgets('a bill is split step by step${arabic ? ', in Arabic' : ''}', (
      tester,
    ) async {
      final c = await phone(tester, arabic: arabic, people: ['Sara']);
      final you = arabic ? 'أنت' : 'You';
      await openMenu(tester);
      expect(enabled(tester, 'splitNext'), isFalse);
      await type(tester, 'addName', 'Omar');
      await tap(tester, 'addNameButton');
      await tapChip(tester, 'recent', 'Sara');
      expect(chip('recent', 'Sara'), findsNothing);
      await tap(tester, 'pickContact');
      expect(chip('inBill', 'Mona'), findsOneWidget);
      await tap(tester, 'splitNext');

      expect(enabled(tester, 'splitNext'), isFalse);
      await addDish(tester, 'Koshari', '95', [], index: 0);
      expect(
        enabled(tester, 'splitNext'),
        isFalse,
        reason: 'nobody ate it yet',
      );
      await tapChip(tester, 'ate.0', you);
      expect(enabled(tester, 'splitNext'), isTrue);
      await addDish(tester, 'Grill', '340', [you, 'Omar', 'Sara'], index: 1);
      await addDish(tester, 'Tahini', '60', [
        you,
        'Omar',
        'Sara',
        'Mona',
      ], index: 2);
      await addDish(
        tester,
        'Mango',
        '120',
        ['Sara', 'Mona'],
        index: 3,
        count: '2',
      );
      expect(said(tester, find.byKey(const Key('editDish.3'))), contains('×2'));
      await tap(tester, 'splitNext');

      // Egypt's 14% and 12% are there already.
      expect(
        tester.widget<Text>(find.byKey(const Key('splitSum'))).data,
        contains('EGP 785.23'),
      );
      await tap(tester, 'splitNext');
      // The user paid, from the Cash Wallet, unless they say otherwise.
      expect(find.byKey(const Key('paidWith')), findsOneWidget);
      await tap(tester, 'splitNext');
      expect(
        tester.widget<Text>(find.byKey(const Key('splitTotal'))).data,
        contains('EGP 785.23'),
      );
      expect(c.read(entryItemsProvider).value, isEmpty);
      expect(tester.takeException(), isNull);
      await tap(tester, 'splitNext');
      expect(find.byKey(const Key('splitNext')), findsNothing);
      await tester.runAsync(() async {
        expect(await c.read(billDraftRepositoryProvider).read(), isNull);
        final wallet = await c
            .read(accountsRepositoryProvider)
            .watchBalances()
            .first;
        expect(wallet.single.balance.minorUnits, -78523);
        final waiting = await c
            .read(entriesRepositoryProvider)
            .watchPending()
            .first;
        expect(waiting, hasLength(3));
      });
      // The Inbox has the Paybacks; one is confirmed there.
      expect(
        said(tester, find.byType(InboxBanner)),
        contains(arabic ? '3 مستحقات' : '3 Paybacks'),
      );
      await tester.tap(find.byType(InboxBanner));
      await settle(tester);
      expect(find.byType(PendingCard), findsWidgets);
      expect(find.byKey(const Key('discardPending')), findsNothing);
      await tester.tap(find.byKey(const Key('confirmPending')).first);
      await settle(tester);
      await tester.runAsync(() async {
        final waiting = await c
            .read(entriesRepositoryProvider)
            .watchPending()
            .first;
        expect(waiting, hasLength(2));
      });
      expect(tester.takeException(), isNull);
      // Settings leads to the People, who still owe and who don't.
      await tester.binding.handlePopRoute();
      await settle(tester);
      await tap(tester, 'openSettings');
      await tester.scrollUntilVisible(
        find.byKey(const Key('settingsPeople')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tap(tester, 'settingsPeople');
      expect(
        find.textContaining(
          arabic ? 'شخصان · فاتورة واحدة' : 'From 2 people · 1 bill',
        ),
        findsOneWidget,
      );
      await tester.drag(find.byType(ListView).last, const Offset(0, -400));
      await settle(tester);
      expect(
        find.textContaining(arabic ? 'تم رد كل شيء' : 'All paid back · 1 bill'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'a Partial Split must reach 100%${arabic ? ', in Arabic' : ''}',
      (tester) async {
        final c = await phone(
          tester,
          arabic: arabic,
          draft:
              BillSplit.start(
                currency: 'EGP',
                day: CalendarDay(2026, 12, 19),
              ).copyWith(
                title: 'Abou Tarek',
                step: SplitStep.dishes,
                people: const [
                  SplitPerson('s', 'Sara'),
                  SplitPerson('m', 'Mona'),
                ],
                dishes: const [
                  SplitDish(
                    name: 'Rice pudding',
                    price: 13500,
                    quantity: 3,
                    eaters: ['s', 'm'],
                  ),
                ],
              ),
        );
        await openMenu(tester);
        expect(
          find.textContaining(
            arabic
                ? 'توقف عند الأطباق'
                : 'Abou Tarek · 3 people · stopped at Dishes',
          ),
          findsOneWidget,
        );
        await tap(tester, 'continueSplit');
        await tap(tester, 'partial.0');
        await type(tester, 'part.s', '60');
        expect(enabled(tester, 'partialDone'), isFalse, reason: '110%');
        await type(tester, 'part.m', '20');
        expect(
          tester.widget<Text>(find.byKey(const Key('percentLeft'))).data,
          contains('20%'),
        );
        expect(enabled(tester, 'partialDone'), isFalse, reason: '80%');
        await type(tester, 'part.m', '40');
        await tap(tester, 'partialDone');
        expect(
          said(tester, find.byKey(const Key('ate.0.s'))),
          contains('Sara 60%'),
        );
        expect(tester.takeException(), isNull);
        await tester.runAsync(() async {
          final kept = await c.read(billDraftRepositoryProvider).read();
          expect(kept!.dishes.single.percents, {'s': 60, 'm': 40});
        });
        // Equal parts are an equal split again.
        await tap(tester, 'partial.0');
        await tap(tester, 'splitEqually');
        await tap(tester, 'partialDone');
        await tester.runAsync(() async {
          final kept = await c.read(billDraftRepositoryProvider).read();
          expect(kept!.dishes.single.percents, isNull);
        });
      },
    );
  }

  testWidgets('extras: who shares the delivery, who paid the deposit, and '
      'what cannot be', (tester) async {
    final c = await phone(
      tester,
      draft: BillSplit.start(currency: 'EGP', day: CalendarDay(2026, 12, 19))
          .copyWith(
            step: SplitStep.extras,
            people: const [SplitPerson('o', 'Omar')],
            dishes: const [
              SplitDish(name: 'Koshari', price: 10000, eaters: [splitMe, 'o']),
            ],
          ),
    );
    await openMenu(tester);
    await tap(tester, 'continueSplit');
    String total() =>
        tester.widget<Text>(find.byKey(const Key('splitSum'))).data!;
    expect(total(), contains('127.68'));
    await type(tester, 'extra.tax', '1000');
    expect(enabled(tester, 'splitNext'), isFalse);
    // Going back leaves the bad number behind.
    await tap(tester, 'splitStep.people');
    expect(find.byKey(const Key('extra.tax')), findsOneWidget);
    await tester.binding.handlePopRoute();
    await settle(tester);
    await tap(tester, 'splitNext');
    expect(enabled(tester, 'splitNext'), isTrue);
    expect(total(), contains('127.68'));
    await type(tester, 'extra.tax', '0');
    expect(total(), contains('112.00'));
    await type(tester, 'extra.discount', '100.01');
    expect(enabled(tester, 'splitNext'), isFalse);
    await type(tester, 'extra.discount', '');
    await type(tester, 'extra.delivery', '10');
    await tap(tester, 'delivery.me');
    await type(tester, 'extra.deposit', '70');
    expect(enabled(tester, 'splitNext'), isFalse, reason: 'nobody paid it');
    await tap(tester, 'deposit.o');
    await tap(tester, 'splitNext');
    expect(find.textContaining("Omar's deposit was"), findsOneWidget);
    expect(find.byKey(const Key('owes.o')), findsNothing);
    await tap(tester, 'splitNext');
    // Omar: 56 of the dish and service, the delivery, less the deposit.
    expect(
      said(tester, find.byKey(const Key('share.o'))),
      allOf(contains('Paid EGP 70.00 deposit'), contains('Gets back EGP 4')),
    );
    expect(said(tester, find.byKey(const Key('share.me'))), contains('EGP 56'));
    expect(tester.takeException(), isNull);
    // Back goes a step back; the draft is kept when it is closed.
    await tester.binding.handlePopRoute();
    await settle(tester);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byKey(const Key('extra.tax')), findsOneWidget);
    await tap(tester, 'closeSplit');
    await tester.runAsync(() async {
      final kept = await c.read(billDraftRepositoryProvider).read();
      expect((kept!.step, kept.deposit), (SplitStep.extras, 7000));
    });
    await openMenu(tester);
    await tap(tester, 'splitStartOver');
    expect(chip('inBill', 'Omar'), findsNothing);
    // It is gone, even when the new one is closed at once.
    await tap(tester, 'closeSplit');
    await tester.runAsync(() async {
      expect(await c.read(billDraftRepositoryProvider).read(), isNull);
    });
  });

  for (final arabic in [false, true]) {
    testWidgets('a receipt a little off shows it, and it can be removed'
        '${arabic ? ', in Arabic' : ''}', (tester) async {
      await phone(
        tester,
        arabic: arabic,
        draft: BillSplit.start(currency: 'EGP', day: CalendarDay(2026, 12, 19))
            .copyWith(
              step: SplitStep.extras,
              people: const [SplitPerson('o', 'Omar')],
              dishes: const [
                SplitDish(
                  name: 'Koshari',
                  price: 10000,
                  eaters: [splitMe, 'o'],
                ),
              ],
              rounding: 20,
            ),
      );
      await openMenu(tester);
      await tap(tester, 'continueSplit');
      String total() =>
          tester.widget<Text>(find.byKey(const Key('splitSum'))).data!;
      expect(total(), contains('127.88'));
      expect(
        said(tester, find.byKey(const Key('extra.rounding'))),
        contains('0.20'),
      );
      expect(tester.takeException(), isNull);
      await tap(tester, 'removeRounding');
      expect(find.byKey(const Key('extra.rounding')), findsNothing);
      expect(total(), contains('127.68'));
    });
  }

  testWidgets('a double tap on Next does not finish the split, and a name '
      'left in the field counts', (tester) async {
    final c = await phone(
      tester,
      draft: BillSplit.start(currency: 'EGP', day: CalendarDay(2026, 12, 19))
          .copyWith(
            people: const [SplitPerson('o', 'Omar')],
            dishes: const [
              SplitDish(name: 'Koshari', price: 10000, eaters: [splitMe, 'o']),
            ],
          ),
    );
    await openMenu(tester);
    await tap(tester, 'continueSplit');
    await tester.enterText(find.byKey(const Key('addName')), 'Sara');
    await tester.pump();
    await tap(tester, 'splitNext');
    expect(chip('ate.0', 'Sara'), findsOneWidget);
    await tap(tester, 'splitNext');
    await tap(tester, 'splitNext');
    final next = tester.getCenter(find.byKey(const Key('splitNext')));
    await tester.tapAt(next);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tapAt(next);
    await settle(tester);
    expect(find.byKey(const Key('splitTotal')), findsOneWidget);
    await tester.runAsync(() async {
      expect(await c.read(billDraftRepositoryProvider).read(), isNotNull);
    });
  });

  testWidgets('someone else paid, and the user is not in it', (tester) async {
    final c = await phone(
      tester,
      draft: BillSplit.start(currency: 'EGP', day: CalendarDay(2026, 12, 19))
          .copyWith(
            step: SplitStep.whoPaid,
            people: const [SplitPerson('o', 'Omar'), SplitPerson('s', 'Sara')],
            taxBp: 0,
            serviceBp: 0,
            dishes: const [
              SplitDish(
                name: 'Koshari',
                price: 9000,
                eaters: [splitMe, 'o', 's'],
              ),
            ],
          ),
    );
    await openMenu(tester);
    await tap(tester, 'continueSplit');
    expect(find.byKey(const Key('owes.s')), findsOneWidget);
    await tap(tester, 'someonePaid');
    expect(find.byKey(const Key('owes.s')), findsNothing);
    await tap(tester, 'payer.s');
    // Not in it, there is nothing to say.
    await tap(tester, 'splitStep.people');
    await tap(tester, 'splitMe');
    await tap(tester, 'splitStep.dishes');
    await tap(tester, 'splitStep.whoPaid');
    expect(find.text("You're not in this bill"), findsOneWidget);
    await tap(tester, 'splitStep.people');
    await tap(tester, 'splitMe');
    await tap(tester, 'splitNext');
    await tap(tester, 'ate.0.me');
    await tap(tester, 'splitNext');
    await tap(tester, 'splitNext');
    await tap(tester, 'splitNext');
    expect(find.text('Your share is saved as an Expense.'), findsOneWidget);
    await tap(tester, 'splitNext');
    await tester.runAsync(() async {
      final entries = c.read(entriesRepositoryProvider);
      expect(await entries.watchPending().first, isEmpty);
      final saved = (await entries.watchEntries().first).single;
      expect((saved.title, saved.amount.minorUnits), ('Shared bill', 3000));
    });
  });

  testWidgets('a bill in another currency asks for the rate there is not', (
    tester,
  ) async {
    await phone(
      tester,
      draft: BillSplit.start(currency: 'USD', day: CalendarDay(2026, 12, 19))
          .copyWith(
            step: SplitStep.whoPaid,
            people: const [SplitPerson('o', 'Omar')],
            dishes: const [
              SplitDish(name: 'Pho', price: 1000, eaters: [splitMe, 'o']),
            ],
          ),
    );
    await openMenu(tester);
    await tap(tester, 'continueSplit');
    expect(enabled(tester, 'splitNext'), isFalse);
    await tap(tester, 'splitRate.USD.EGP');
    await tester.enterText(find.byType(TextField).last, '50');
    await settle(tester);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle(tester);
    expect(enabled(tester, 'splitNext'), isTrue);
    await tap(tester, 'splitNext');
    await tap(tester, 'splitNext');
    expect(find.byKey(const Key('splitNext')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a currency that leaves the deposit too big goes back to it', (
    tester,
  ) async {
    await phone(
      tester,
      people: ['You'],
      draft: BillSplit.start(currency: 'EGP', day: CalendarDay(2026, 12, 19))
          .copyWith(
            step: SplitStep.share,
            people: const [SplitPerson('o', 'Omar'), SplitPerson('p', 'Omar')],
            dishes: const [
              SplitDish(name: 'Koshari', price: 10000, eaters: [splitMe, 'o']),
            ],
            deposit: 12000,
            depositBy: () => 'o',
          ),
    );
    await openMenu(tester);
    await tap(tester, 'continueSplit');
    await tester.tap(find.byKey(const Key('splitMenu')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('splitCurrency')));
    await settle(tester);
    await tester.enterText(find.byType(TextField).last, 'USD');
    await settle(tester);
    await tester.tap(find.textContaining('USD').last);
    await settle(tester);
    expect(find.byKey(const Key('extra.deposit')), findsOneWidget);
    expect(enabled(tester, 'splitNext'), isFalse);
    // Two People with one name are two chips.
    expect(chip('deposit', 'Omar'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('another currency brings its own tax, and a dish can be deleted '
      'and brought back', (tester) async {
    await phone(
      tester,
      draft: BillSplit.start(currency: 'EGP', day: CalendarDay(2026, 12, 19))
          .copyWith(
            step: SplitStep.dishes,
            people: const [SplitPerson('o', 'Omar')],
            dishes: const [
              SplitDish(name: 'Pho', price: 1000, eaters: [splitMe, 'o']),
            ],
          ),
    );
    await openMenu(tester);
    await tap(tester, 'continueSplit');
    await tap(tester, 'deleteDish.0');
    expect(find.byKey(const Key('dish.0')), findsNothing);
    // What is changed meanwhile stays.
    await addDish(tester, 'Tea', '5', ['You'], index: 0);
    await tester.tap(find.text('Undo'));
    await settle(tester);
    expect(said(tester, find.byKey(const Key('dish.0'))), contains('Pho'));
    expect(said(tester, find.byKey(const Key('dish.1'))), contains('Tea'));
    await tap(tester, 'deleteDish.1');
    await tester.tap(find.byKey(const Key('splitMenu')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('splitCurrency')));
    await settle(tester);
    await tester.enterText(find.byType(TextField).last, 'USD');
    await settle(tester);
    await tester.tap(find.textContaining('USD').last);
    await settle(tester);
    expect(
      said(tester, find.byKey(const Key('dish.0'))),
      contains('USD 10.00'),
    );
    await tap(tester, 'splitNext');
    expect(
      tester.widget<Text>(find.byKey(const Key('splitSum'))).data,
      contains('USD 10.00'),
    );
  });

  final done = BillSplit(
    currency: 'EGP',
    day: CalendarDay(2026, 12, 19),
    title: 'Abou Tarek',
    step: SplitStep.whoPaid,
    taxBp: 0,
    serviceBp: 0,
    people: const [SplitPerson('o', 'Omar')],
    dishes: const [
      SplitDish(name: 'Koshary', price: 10000, eaters: [splitMe, 'o']),
    ],
  );

  for (final arabic in [false, true]) {
    testWidgets('the bill and one share go out as text, in either language'
        '${arabic ? ', in Arabic' : ''}', (tester) async {
      await phone(tester, arabic: arabic, draft: done);
      await openMenu(tester);
      await tap(tester, 'continueSplit');
      await tap(tester, 'splitNext');
      final preview = find.byKey(const Key('messagePreview'));
      String previewed() => tester
          .widget<Text>(preview)
          .data!
          .replaceAll(RegExp('[\u200e\u200f\u2066-\u2069]'), '');
      const english =
          'Abou Tarek · Sat, Dec 19\nKoshary 100.00\nTotal EGP 100.00\n\n'
          'Omar EGP 50.00';
      expect(previewed() == english, !arabic);
      await tap(tester, 'shareBill');
      expect(shared.single, previewed());

      await tap(tester, 'messageLanguage');
      await tester.tap(find.text(arabic ? 'English' : 'العربية').last);
      await settle(tester);
      expect(
        tester.widget<Text>(preview).textDirection,
        arabic ? TextDirection.ltr : TextDirection.rtl,
      );
      await tap(tester, 'shareBill');
      expect(shared.last, previewed());
      expect(shared.last == english, arabic);
      await tap(tester, 'shareOne.o');
      expect(shared.last, contains(arabic ? 'Sat, Dec 19' : 'ديسمبر'));
      expect(shared.last, endsWith('Koshary\n\nOmar EGP 50.00'));
      // Sharing saves nothing: the bill is still open.
      expect(find.byKey(const Key('splitNext')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a share sheet that does not open is said', (tester) async {
    shareFails = true;
    await phone(tester, draft: done);
    await openMenu(tester);
    await tap(tester, 'continueSplit');
    await tap(tester, 'splitNext');
    await tap(tester, 'shareBill');
    expect(find.textContaining("Couldn't open the share sheet"), findsOne);
  });

  Future<void> fillExpense(WidgetTester tester) async {
    await openAddExpense(tester);
    await type(tester, 'amount', '300');
    await type(tester, 'title', 'Dinner');
    await tap(tester, 'splitThisBill');
  }

  for (final arabic in [false, true]) {
    testWidgets('Add Expense splits what was paid, and is done once that is '
        'saved${arabic ? ', in Arabic' : ''}', (tester) async {
      final c = await phone(tester, arabic: arabic, people: ['Omar']);
      await fillExpense(tester);
      await tapChip(tester, 'recent', 'Omar');
      await tap(tester, 'splitNext');
      expect(
        said(tester, find.byKey(const Key('dish.0'))),
        allOf(contains('Dinner'), contains('EGP 300.00')),
      );
      await tapChip(tester, 'ate.0', arabic ? 'أنت' : 'You');
      await tapChip(tester, 'ate.0', 'Omar');
      await tap(tester, 'splitNext');
      await tap(tester, 'splitNext');
      await tap(tester, 'splitNext');
      expect(
        said(tester, find.byKey(const Key('share.me'))),
        contains('EGP 150.00'),
        reason: 'no tax or service on top of what was paid',
      );
      await tap(tester, 'splitNext');
      // Both have closed, and only the split was saved.
      expect(find.byKey(const Key('amount')), findsNothing);
      final expenses = await tester.runAsync(
        () => c
            .read(databaseProvider)
            .select(c.read(databaseProvider).entries)
            .get(),
      );
      expect(expenses!.where((e) => e.type == EntryType.expense), hasLength(1));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a split closed before it is saved leaves the form as it was', (
    tester,
  ) async {
    await phone(tester);
    await fillExpense(tester);
    await tester.tap(find.byKey(const Key('closeSplit')));
    await settle(tester);
    expect(find.text('Dinner'), findsOneWidget);
    // Only an Expense is a bill.
    await see(tester, find.text('Income'));
    await tester.tap(find.text('Income'));
    await settle(tester);
    expect(find.byKey(const Key('splitThisBill')), findsNothing);
  });

  Future<List<Entry>> saved(WidgetTester tester, ProviderContainer c) async {
    final db = c.read(databaseProvider);
    return (await tester.runAsync(() => db.select(db.entries).get()))!;
  }

  Future<void> addOmar(WidgetTester tester) async {
    await tapChip(tester, 'recent', 'Omar');
    await tap(tester, 'splitNext');
    await tapChip(tester, 'ate.0', 'You');
    await tapChip(tester, 'ate.0', 'Omar');
  }

  Future<void> close(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('closeSplit')));
    await settle(tester);
  }

  testWidgets('a split closed and opened again from the form is still its '
      'own', (tester) async {
    final c = await phone(tester, people: ['Omar']);
    await fillExpense(tester);
    await addOmar(tester);
    await close(tester);
    await tap(tester, 'splitThisBill');
    // Where it was, without asking.
    await tap(tester, 'splitNext');
    await tap(tester, 'splitNext');
    await tap(tester, 'splitNext');
    await tap(tester, 'splitNext');
    expect(find.byKey(const Key('amount')), findsNothing);
    final entries = await saved(tester, c);
    expect(entries.where((e) => e.type == EntryType.expense), hasLength(1));
  });

  testWidgets('saving the form instead ends its unfinished split', (
    tester,
  ) async {
    final c = await phone(tester, people: ['Omar']);
    await fillExpense(tester);
    await addOmar(tester);
    await close(tester);
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(await saved(tester, c), hasLength(1));
    final draft = await tester.runAsync(
      () => c.read(billDraftRepositoryProvider).read(),
    );
    expect(draft, isNull);
  });

  testWidgets('a form changed since its split starts another', (tester) async {
    await phone(tester, people: ['Omar']);
    await fillExpense(tester);
    await addOmar(tester);
    await close(tester);
    await type(tester, 'amount', '500');
    await tap(tester, 'splitThisBill');
    expect(chip('recent', 'Omar'), findsOneWidget);
    await tapChip(tester, 'recent', 'Omar');
    await tap(tester, 'splitNext');
    expect(said(tester, find.byKey(const Key('dish.0'))), contains('500.00'));
  });

  testWidgets('finishing an older split keeps the form open', (tester) async {
    await phone(tester, draft: done);
    await fillExpense(tester);
    await tap(tester, 'continueSplit');
    await tap(tester, 'splitNext');
    await tap(tester, 'splitNext');
    expect(find.text('Dinner'), findsOneWidget);
    expect(find.byKey(const Key('splitThisBill')), findsOneWidget);
  });

  /// The split of an invented receipt, at its dishes.
  BillSplit receipt(String items, {int paid = 0}) => formSplit(
    BillSplit.start(currency: 'EGP', day: CalendarDay(2026, 12, 22)).copyWith(
      step: SplitStep.dishes,
      people: const [SplitPerson('omar', 'Omar')],
      description: items,
    ),
    paid,
    name: 'Bill',
    rest: 'Everything else',
  );
  Future<void> openDraft(WidgetTester tester) async {
    await openMenu(tester);
    await tap(tester, 'continueSplit');
  }

  for (final arabic in [false, true]) {
    testWidgets(
      'one answer sorts out a receipt${arabic ? ', in Arabic' : ''}',
      (tester) async {
        await phone(
          tester,
          arabic: arabic,
          draft: receipt('40 كفتة 12 2\n45 أرز 14 3\n9 سلطة 8 1.5\nTea 5.00'),
        );
        await openDraft(tester);
        expect(
          said(tester, find.byKey(const Key('unclearLines'))),
          contains('3'),
        );
        await tap(tester, 'sortLines');
        expect(said(tester, find.byKey(const Key('lineRead'))), '40 كفتة 12 2');
        // The buttons run as the line does, also on an English phone.
        expect(
          tester.getCenter(find.byKey(const Key('lineNumber.0'))).dx,
          greaterThan(
            tester.getCenter(find.byKey(const Key('lineNumber.2'))).dx,
          ),
        );
        await tap(tester, 'lineNumber.0');
        // The total can't be the quantity too.
        expect(
          tester
              .widget<OutlinedButton>(find.byKey(const Key('lineNumber.0')))
              .onPressed,
          isNull,
        );
        await tap(tester, 'lineNumber.2');
        expect(
          said(tester, find.byKey(const Key('lineResult.0'))),
          allOf(contains('كفتة ×2'), contains('40.00')),
        );
        expect(find.byKey(const Key('lineMisfit.0')), findsNothing);
        expect(find.byKey(const Key('lineMisfit.2')), findsOneWidget);
        // Nothing is used yet, and another answer can be given.
        await tap(tester, 'changeAnswer');
        await tap(tester, 'lineNumber.0');
        await tap(tester, 'lineNumber.2');
        await tap(tester, 'useAnswer');
        expect(find.byKey(const Key('unclearLines')), findsNothing);
        expect(
          said(tester, find.byKey(const Key('dish.1'))),
          allOf(contains('أرز ×3'), contains('45.00')),
        );
        expect(find.byKey(const Key('checkDish.1')), findsNothing);
        // The one it didn't fit is marked until the user has seen to it.
        expect(find.byKey(const Key('checkDish.2')), findsOneWidget);
        await tap(tester, 'editDish.2');
        await tap(tester, 'saveDish');
        expect(find.byKey(const Key('checkDish.2')), findsNothing);
      },
    );
  }

  testWidgets('an answer for a shop comes back as a suggestion', (
    tester,
  ) async {
    final bill = receipt('40 Kofta 12 2').copyWith(title: 'Nile Grill');
    final c = await phone(tester, draft: bill);
    await tester.runAsync(
      () => c
          .read(savedAnswersRepositoryProvider)
          .rememberLayout(
            'Nile Grill',
            const LineAnswer(shape: '<>>', total: 0, quantity: 2),
          ),
    );
    await openDraft(tester);
    await tap(tester, 'sortLines');
    expect(
      said(tester, find.byKey(const Key('lineResult.0'))),
      allOf(contains('Kofta ×2'), contains('40.00')),
    );
    await tap(tester, 'useAnswer');
    final saved = await tester.runAsync(
      () => c.read(savedAnswersRepositoryProvider).layoutsOf('Nile Grill'),
    );
    expect(saved!.single.matches, 2);
    // Used, and then found wrong.
    await tap(tester, 'editDish.0');
    await tester.enterText(find.byKey(const Key('dishPrice')), '12');
    await tap(tester, 'saveDish');
    final doubted = await tester.runAsync(
      () => c.read(savedAnswersRepositoryProvider).layoutsOf('Nile Grill'),
    );
    expect(doubted!.single.matches, 0);
  });

  testWidgets('correcting a dish it filled in makes it ask again', (
    tester,
  ) async {
    final c = await phone(tester);
    final repo = c.read(savedAnswersRepositoryProvider);
    await tester.runAsync(() async {
      for (var i = 0; i < 3; i++) {
        await repo.rememberLayout(
          'Nile Grill',
          const LineAnswer(shape: '<>>', total: 0, quantity: 2),
        );
      }
      await c
          .read(billDraftRepositoryProvider)
          .save(
            await repo.settled(
              receipt('40 Kofta 12 2').copyWith(title: 'Nile Grill'),
              'Nile Grill',
              '',
            ),
          );
    });
    Future<int> matches() async =>
        (await tester.runAsync(() => repo.layoutsOf('Nile Grill')))!
            .single
            .matches;
    await openDraft(tester);
    expect(find.byKey(const Key('unclearLines')), findsNothing);
    await tap(tester, 'editDish.0');
    await tester.enterText(find.byKey(const Key('dishName')), 'Kofta plate');
    await tap(tester, 'saveDish');
    // A better name is no correction.
    expect(await matches(), 3);
    await tap(tester, 'editDish.0');
    await tester.enterText(find.byKey(const Key('dishPrice')), '12');
    await tap(tester, 'saveDish');
    expect(await matches(), 0);
  });

  testWidgets('of two numbers, the other is a quantity or a price', (
    tester,
  ) async {
    await phone(tester, draft: receipt('70.00 Kofta 2'));
    await openDraft(tester);
    await tap(tester, 'sortLines');
    await tap(tester, 'lineNumber.0');
    await tap(tester, 'otherIsPrice');
    expect(
      said(tester, find.byKey(const Key('lineResult.0'))),
      allOf(contains('Kofta'), isNot(contains('×'))),
    );
    await tap(tester, 'changeAnswer');
    await tap(tester, 'lineNumber.0');
    await tap(tester, 'otherIsQuantity');
    await tap(tester, 'useAnswer');
    expect(said(tester, find.byKey(const Key('dish.0'))), contains('Kofta ×2'));
  });

  testWidgets('skipping marks the lines, and closing the question does not', (
    tester,
  ) async {
    await phone(tester, draft: receipt('40 Kofta 12 2'));
    await openDraft(tester);
    await tap(tester, 'sortLines');
    await tester.tapAt(const Offset(10, 10));
    await settle(tester);
    expect(find.byKey(const Key('unclearLines')), findsOneWidget);
    expect(find.byKey(const Key('checkDish.0')), findsNothing);
    await tap(tester, 'skipLines');
    expect(find.byKey(const Key('unclearLines')), findsNothing);
    expect(find.byKey(const Key('checkDish.0')), findsOneWidget);
  });

  testWidgets('a clear receipt never asks', (tester) async {
    await phone(tester, draft: receipt('24 Kofta 12 2'));
    await openDraft(tester);
    expect(find.byKey(const Key('unclearLines')), findsNothing);
    expect(find.byKey(const Key('checkDish.0')), findsNothing);
  });

  testWidgets('going on without an answer is skipping', (tester) async {
    final c = await phone(tester, draft: receipt('40 Kofta 12 2'));
    await openDraft(tester);
    await tapChip(tester, 'ate.0', 'Omar');
    await tap(tester, 'splitNext');
    final draft = await tester.runAsync(
      () => c.read(billDraftRepositoryProvider).read(),
    );
    expect(draft!.unclear, isEmpty);
    expect(draft.dishes.single.check, isTrue);
  });
}
