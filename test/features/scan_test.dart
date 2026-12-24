import 'dart:convert';
import 'dart:io';

import 'package:qirsh/features/split/split_screen.dart';
import 'package:qirsh/domain/entry.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/widgets/currency_sheet.dart';
import 'package:qirsh/core/widgets/widgets.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/ocr.dart';
import 'package:qirsh/domain/receipt_reading.dart';
import 'package:qirsh/features/entries/edit_entry_screen.dart';
import 'package:qirsh/features/inbox/inbox_providers.dart';
import 'package:qirsh/features/models/model_controller.dart';
import 'package:qirsh/features/reading/receipt_reader.dart';

import '../helpers.dart';
import '../model_helpers.dart';
import '../widget_helpers.dart';

/// One white pixel.
final photo = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8/5+hHgAHggJ/'
  'PchI7wAAAABJRU5ErkJggg==',
);

/// Finds the same lines on every photo. They are invented.
class FakeOcr implements OcrEngine {
  FakeOcr(this.rows);

  final List<String> rows;
  Uint8List? asked;

  @override
  Future<List<List<OcrLine>>> read(Uint8List photo) async {
    asked = photo;
    return [
      [
        for (final (i, text) in rows.indexed)
          (x: 100, y: 40.0 * i, width: 200, height: 20, slope: 0, text: text),
      ],
    ];
  }
}

const bill = ['BLUE CUP', 'Latte 70.00', 'Cake 95.50', 'Total 165.50'];

Future<void> drain(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }
  await settle(tester);
}

Future<(ProviderContainer, FakeOcr)> start(
  WidgetTester tester,
  FakeReceiptPhotos photos, {
  List<String> rows = bill,
  bool arabic = false,
  double textScale = 1,
  FakeLocationSource? location,
  FakeRateSource? rates,
  List<Override> model = const [],
}) async {
  final ocr = FakeOcr(rows);
  final c = makeContainer(
    photos: photos,
    location: location,
    rates: rates,
    overrides: [
      receiptReaderProvider.overrideWithValue(OcrReceiptReader(ocr)),
      ...model,
    ],
  );
  await tester.runAsync(() async {
    await c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP');
    await c.read(accountsRepositoryProvider).ensureCashWallet('EGP');
  });
  await pumpQirsh(
    tester,
    c,
    textScale: textScale,
    phoneStorage: {'locale': arabic ? 'ar' : 'en'},
  );
  await drain(tester);
  return (c, ocr);
}

Future<List<ReadingState>> states(
  WidgetTester tester,
  ProviderContainer c,
) async => (await tester.runAsync(
  () async => [
    for (final j in await c.read(readingJobsRepositoryProvider).watch().first)
      j.state,
  ],
))!;

void main() {
  testWidgets('a photo from the camera becomes a Pending Expense to check', (
    tester,
  ) async {
    final (c, ocr) = await start(tester, FakeReceiptPhotos()..taken = photo);
    await tester.tap(find.byKey(const Key('quickEntryScan')));
    await settle(tester);
    expect(find.text('Scan a receipt'), findsOneWidget);
    await tester.tap(find.byKey(const Key('scan.camera')));
    await drain(tester);
    expect(
      find.text('Reading your receipt. It will wait in your Inbox.'),
      findsOneWidget,
    );
    expect(ocr.asked, photo);
    final pending = (await tester.runAsync(
      () => c.read(entriesRepositoryProvider).watchPending().first,
    ))!.single;
    expect(pending.title, 'BLUE CUP');
    expect(pending.description, 'Latte 70.00\nCake 95.50');
    expect(pending.paid, Money(16550, 'EGP'));

    // The form shows where it came from, and the photo.
    await tester.tap(find.byType(InboxBanner));
    await drain(tester);
    await tester.tap(find.text('BLUE CUP'));
    await drain(tester);
    expect(find.byType(EditEntryScreen), findsOneWidget);
    expect(
      find.text('Read from a receipt. Check it before saving.'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('seePhoto')));
    await drain(tester);
    expect(find.byType(InteractiveViewer), findsOneWidget);

    // Confirmed, its photo is gone.
    await tester.runAsync(
      () => c.read(entriesRepositoryProvider).confirm(pending.id),
    );
    await drain(tester);
    expect(
      await tester.runAsync(
        () => c.read(readingJobsRepositoryProvider).photoOf(pending.id),
      ),
      isNull,
    );
  });

  for (final arabic in [false, true]) {
    testWidgets('where the model read another total, a tap takes it '
        '(${arabic ? 'RTL' : 'LTR'})', (tester) async {
      final phone = Directory.systemTemp.createTempSync('qirsh_scan_model');
      addTearDown(() => phone.deleteSync(recursive: true));
      installInto(phone);
      final (c, _) = await start(
        tester,
        FakeReceiptPhotos()..taken = photo,
        arabic: arabic,
        textScale: 1.3,
        model: modelOn(phone, FakeLanguageModel('{"total":"95.50"}')),
      );
      await tester.runAsync(() async {
        await c.read(modelBetaProvider.future);
        await c.read(modelBetaProvider.notifier).set(true);
      });
      await tester.tap(find.byKey(const Key('quickEntryScan')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('scan.camera')));
      await drain(tester);
      expect(await states(tester, c), [ReadingState.partial]);
      await tester.tap(find.byType(InboxBanner));
      await drain(tester);
      // The snackbar covers the buttons until it goes.
      await tester.pump(const Duration(seconds: 6));
      await settle(tester);
      await tester.ensureVisible(find.byKey(const Key('fillReading')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('fillReading')));
      await drain(tester);
      String amount() => tester
          .widget<TextField>(
            find.descendant(
              of: find.byKey(const Key('amount'), skipOffstage: false),
              matching: find.byType(TextField, skipOffstage: false),
              skipOffstage: false,
            ),
          )
          .controller!
          .text;
      expect(amount(), '165.50');
      await Scrollable.ensureVisible(
        tester.element(find.byKey(const Key('modelRead.amount'))),
        alignment: .5,
      );
      await settle(tester);
      await tester.tap(find.byKey(const Key('modelRead.amount')));
      await settle(tester);
      expect(amount(), '95.50');
      await Scrollable.ensureVisible(
        tester.element(find.byKey(const Key('rulesRead.amount'))),
        alignment: .5,
      );
      await settle(tester);
      await tester.tap(find.byKey(const Key('rulesRead.amount')));
      await settle(tester);
      expect(amount(), '165.50');
      expect(tester.takeException(), isNull);
    });
  }

  for (final arabic in [false, true]) {
    testWidgets('its bill is split with the items as dishes, and the Entry is '
        'not kept too (${arabic ? 'RTL' : 'LTR'})', (tester) async {
      final (c, _) = await start(
        tester,
        FakeReceiptPhotos()..taken = photo,
        arabic: arabic,
        textScale: 1.3,
      );
      await tester.runAsync(
        () => c.read(peopleRepositoryProvider).named('Omar'),
      );
      Future<void> tap(Finder what) async {
        await tester.ensureVisible(what.first);
        await settle(tester);
        await tester.tap(what.first);
        await drain(tester);
      }

      await tap(find.byKey(const Key('quickEntryScan')));
      await tap(find.byKey(const Key('scan.camera')));
      // The snackbar covers the buttons until it goes.
      await tester.pump(const Duration(seconds: 6));
      await settle(tester);
      await tap(find.byType(InboxBanner));
      await tap(find.text('BLUE CUP'));
      await tap(find.byKey(const Key('splitThisBill')));
      expect(find.byType(SplitScreen), findsOneWidget);
      await tap(find.text('Omar'));
      await tap(find.byKey(const Key('splitNext')));
      for (final dish in ['Latte', 'Cake']) {
        expect(find.textContaining(dish), findsWidgets);
      }
      // Left, and gone on with after the receipt was opened again.
      for (final screen in [SplitScreen, EditEntryScreen]) {
        Navigator.of(tester.element(find.byType(screen))).pop();
        await drain(tester);
      }
      await tap(find.text('BLUE CUP'));
      await tap(find.byKey(const Key('splitThisBill')));
      await tap(find.byKey(const Key('continueSplit')));
      expect(find.byType(SplitScreen), findsOneWidget);
      for (final i in [0, 1]) {
        for (final who in [if (arabic) 'أنت' else 'You', 'Omar']) {
          await tap(
            find.descendant(
              of: find.byWidgetPredicate(
                (w) => switch (w.key) {
                  ValueKey<String>(:final value) => value.startsWith('ate.$i.'),
                  _ => false,
                },
              ),
              matching: find.text(who),
            ),
          );
        }
      }
      for (var i = 0; i < 4; i++) {
        await tap(find.byKey(const Key('splitNext')));
      }
      expect(find.byType(SplitScreen), findsNothing);
      expect(find.byType(EditEntryScreen), findsNothing);
      final expenses = (await tester.runAsync(
        () => (c.read(databaseProvider).select(c.read(databaseProvider).entries)
              ..where((e) => e.deleted.not()))
            .get(),
      ))!.where((e) => e.type == EntryType.expense);
      expect(expenses.single.status, EntryStatus.confirmed);
      expect(await states(tester, c), isEmpty);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('without a total the form says so, and the photo is there', (
    tester,
  ) async {
    final (c, _) = await start(
      tester,
      FakeReceiptPhotos()..picked = photo,
      rows: ['BLUE CUP', 'Latte 70.00', 'Cake 95.50'],
    );
    // The Add menu leads to the same sheet.
    await tester.tap(find.byKey(const Key('quickEntryAdd')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('addMenu.scan')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('scan.gallery')));
    await drain(tester);
    expect(await states(tester, c), [ReadingState.partial]);
    await tester.tap(find.byType(InboxBanner));
    await drain(tester);
    await tester.tap(find.text('Fill it in'));
    await drain(tester);
    expect(find.text('No total found: type it'), findsOneWidget);
    expect(find.byKey(const Key('seePhoto')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('amount')), '165.50');
    await settle(tester);
    expect(find.text('No total found: type it'), findsNothing);
  });

  testWidgets('abroad, a receipt that names no currency is in the local one', (
    tester,
  ) async {
    await start(
      tester,
      FakeReceiptPhotos()..taken = photo,
      rows: ['QUAN PHO', 'Pho bo 150.000'],
      location: FakeLocationSource('Asia/Ho_Chi_Minh', 'VN'),
    );
    await tester.tap(find.byKey(const Key('quickEntryScan')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('scan.camera')));
    await drain(tester);
    await tester.tap(find.byType(InboxBanner));
    await drain(tester);
    await tester.tap(find.byKey(const Key('fillReading')));
    await drain(tester);
    expect(
      find.descendant(
        of: find.byKey(const Key('currencyPill')),
        matching: find.text('VND'),
      ),
      findsOneWidget,
    );
  });

  for (final (cash, arabic) in [(true, false), (false, false), (true, true)]) {
    testWidgets('the currency of a read receipt can be changed, paid '
        '${cash ? 'in cash' : 'by card'}${arabic ? ', in Arabic' : ''}', (
      tester,
    ) async {
      final (c, _) = await start(
        tester,
        FakeReceiptPhotos()..taken = photo,
        rates: FakeRateSource()..rates['USD>EGP'] = '50',
        arabic: arabic,
      );
      String? bank, card;
      if (!cash) {
        bank = await tester.runAsync(
          () => c
              .read(accountsRepositoryProvider)
              .createBankAccountWithCards(
                name: 'CIB',
                currency: 'EGP',
                cards: [(name: 'Visa', last4: '4521')],
              ),
        );
        await drain(tester);
      }
      await tester.tap(find.byKey(const Key('quickEntryScan')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('scan.camera')));
      await drain(tester);
      if (!cash) {
        await tester.runAsync(() async {
          final db = c.read(databaseProvider);
          final read = await db.select(db.entries).getSingle();
          card = (await db.select(db.debitCards).getSingle()).id;
          await c
              .read(entriesRepositoryProvider)
              .update(read.id, accountId: bank, debitCard: Value(card));
        });
        await drain(tester);
      }
      await tester.tap(find.byType(InboxBanner));
      await drain(tester);
      await tester.tap(find.text('BLUE CUP'));
      await drain(tester);
      Future<void> tap(Finder f) async {
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await drain(tester);
      }

      final pill = find.byKey(const Key('currencyPill'));
      await tap(pill);
      await tester.enterText(
        find.descendant(
          of: find.byType(CurrencySheet),
          matching: find.byType(TextField),
        ),
        'USD',
      );
      await settle(tester);
      await tester.tap(find.byKey(const Key('currency.USD')));
      await drain(tester);
      expect(
        find.descendant(of: pill, matching: find.text('USD')),
        findsOneWidget,
      );
      // What was said about the receipt covers Save until it goes.
      await tester.pump(const Duration(seconds: 6));
      await settle(tester);
      await tester.tap(find.text(arabic ? 'حفظ' : 'Save'));
      await drain(tester);
      expect(find.byType(EditEntryScreen), findsNothing);
      final entry = (await tester.runAsync(
        () => latest(c, pendingEntriesProvider.future),
      ))!.single;
      expect(entry.paid, Money(16550, 'USD'));
      expect(entry.title, 'BLUE CUP');
      expect(entry.amount, cash ? entry.paid : Money(827500, 'EGP'));
      expect(entry.original, cash ? isNull : Money(16550, 'USD'));
      expect(entry.debitCardId, card);
      // What else changed fails: the amount stays as it was too.
      await tester.runAsync(() async {
        final entries = c.read(entriesRepositoryProvider);
        await expectLater(
          entries.repay(
            entry.id,
            amount: Money(100, 'USD'),
            accountId: entry.legs.single.accountId,
            paidDate: entry.paidDate,
            then: () => throw StateError('no'),
          ),
          throwsStateError,
        );
        final after = await latest(c, pendingEntriesProvider.future);
        expect(after.single.paid, entry.paid);
      });
    });
  }

  testWidgets('going back from the camera adds nothing', (tester) async {
    final (c, _) = await start(tester, FakeReceiptPhotos());
    await tester.tap(find.byKey(const Key('quickEntryScan')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('scan.camera')));
    await drain(tester);
    expect(await states(tester, c), isEmpty);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('a refused camera says so', (tester) async {
    await start(tester, FakeReceiptPhotos()..refused = true);
    await tester.tap(find.byKey(const Key('quickEntryScan')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('scan.camera')));
    await drain(tester);
    expect(find.textContaining("Couldn't get a photo"), findsOneWidget);
  });

  testWidgets('a photo Android closed Qirsh on is read at the next start', (
    tester,
  ) async {
    final (c, ocr) = await start(tester, FakeReceiptPhotos()..left = photo);
    expect(ocr.asked, photo);
    final pending = await tester.runAsync(
      () => c.read(entriesRepositoryProvider).watchPending().first,
    );
    expect(pending, hasLength(1));
    expect(pending!.single.paidDate, CalendarDay(2026, 12, 12));
  });

  for (final arabic in [false, true]) {
    testWidgets('the sheet and the form fit at 1.3, Arabic: $arabic', (
      tester,
    ) async {
      await start(
        tester,
        FakeReceiptPhotos()..taken = photo,
        rows: ['BLUE CUP', 'Latte 70.00', 'Cake 95.50'],
        arabic: arabic,
        textScale: 1.3,
      );
      await tester.tap(find.byKey(const Key('quickEntryScan')));
      await settle(tester);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const Key('scan.camera')));
      await drain(tester);
      await tester.tap(find.byType(InboxBanner));
      await drain(tester);
      await tester.tap(find.byKey(const Key('fillReading')));
      await drain(tester);
      expect(
        find.text(
          arabic ? 'لم يُعثر على الإجمالي: اكتبه' : 'No total found: type it',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
