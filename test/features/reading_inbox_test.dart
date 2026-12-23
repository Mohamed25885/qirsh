import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/widgets/widgets.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/entry_item.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/quick_entry_parser.dart';
import 'package:qirsh/domain/language_model.dart';
import 'package:qirsh/domain/receipt_reading.dart';
import 'package:qirsh/features/entries/add_entry_screen.dart';
import 'package:qirsh/features/entries/edit_entry_screen.dart';
import 'package:qirsh/features/entries/entries_providers.dart';
import 'package:qirsh/features/inbox/inbox_providers.dart';
import 'package:qirsh/features/reading/reading_queue.dart';
import 'package:qirsh/features/reading/receipt_reader.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

/// Says it is on the total, and then answers [answer] when told to.
class SlowReader implements ReceiptReader {
  final answer = Completer<ReceiptDraft?>();

  @override
  Future<ReceiptDraft?> read(
    Uint8List photo,
    QuickEntryContext known, {
    required void Function(ReadingStep step) onStep,
    LanguageModel? model,
  }) {
    onStep(ReadingStep.readingTotal);
    return answer.future;
  }
}

Future<void> drain(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }
  await settle(tester);
}

/// The app on Home with one receipt handed over, in [state].
Future<(ProviderContainer, SlowReader, FakeReminderScheduler, String)> start(
  WidgetTester tester, {
  ReadingState state = ReadingState.waiting,
  ReceiptDraft? draft,
  bool arabic = false,
  double textScale = 1,
}) async {
  final reader = SlowReader(), told = FakeReminderScheduler();
  final c = makeContainer(
    reminders: told,
    overrides: [receiptReaderProvider.overrideWithValue(reader)],
  );
  late String id;
  await tester.runAsync(() async {
    await c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP');
    await c.read(accountsRepositoryProvider).ensureCashWallet('EGP');
    final jobs = c.read(readingJobsRepositoryProvider);
    id = await jobs.add(Uint8List(3), DateTime.utc(2026, 12, 12));
    if (state != ReadingState.waiting) await jobs.finish(id, state, draft);
  });
  await pumpQirsh(
    tester,
    c,
    textScale: textScale,
    phoneStorage: {'locale': arabic ? 'ar' : 'en'},
  );
  await drain(tester);
  return (c, reader, told, id);
}

Future<List<EntryItem>> read(
  WidgetTester tester,
  ProviderContainer c, {
  bool pending = false,
}) async => (await tester.runAsync(
  () => latest(
    c,
    pending ? pendingEntriesProvider.future : entryItemsProvider.future,
  ),
))!;

Future<int> jobs(WidgetTester tester, ProviderContainer c) async =>
    (await tester.runAsync(() => latest(c, readingJobsProvider.future)))!
        .length;

void main() {
  testWidgets('it shows at once with its step, and becomes a Pending Entry', (
    tester,
  ) async {
    final (c, reader, told, id) = await start(tester);
    expect(find.text('Reading 1 receipt'), findsOneWidget);
    await tester.tap(find.byType(InboxBanner));
    await drain(tester);
    expect(find.text('Reading…'), findsOneWidget);
    expect(find.text('Reading the total'), findsOneWidget);

    reader.answer.complete(
      ReceiptDraft(title: 'Blue Cup', amount: Money(18500, 'EGP')),
    );
    await drain(tester);
    expect(find.text('Reading…'), findsNothing);
    expect(find.text('Blue Cup'), findsOneWidget);
    expect(told.readings[id]!.title, 'Your receipt is ready');

    told.tapReading!(id);
    await drain(tester);
    expect(find.byType(EditEntryScreen), findsOneWidget);
  });

  testWidgets('tapping the notification works from any tab', (tester) async {
    final (_, reader, told, id) = await start(tester);
    await tester.tap(
      find
          .descendant(
            of: find.byType(FloatingNavBar),
            matching: find.byType(InkWell),
          )
          .last,
    );
    await drain(tester);
    reader.answer.complete(
      ReceiptDraft(title: 'Blue Cup', amount: Money(18500, 'EGP')),
    );
    await drain(tester);
    told.tapReading!(id);
    await drain(tester);
    expect(find.byType(EditEntryScreen), findsOneWidget);
  });

  testWidgets('Try again still tells when the user has left the Inbox', (
    tester,
  ) async {
    final (_, reader, told, id) = await start(
      tester,
      state: ReadingState.nothing,
    );
    await tester.tap(find.byType(InboxBanner));
    await drain(tester);
    await tester.tap(find.byKey(const Key('retryReading')));
    await drain(tester);
    await tester.pageBack();
    await drain(tester);
    reader.answer.complete(ReceiptDraft(amount: Money(100, 'EGP')));
    await drain(tester);
    expect(told.readings[id]!.title, 'Your receipt is ready');
  });

  testWidgets('Cancel drops it', (tester) async {
    final (c, _, _, _) = await start(tester);
    await tester.tap(find.byType(InboxBanner));
    await drain(tester);
    await tester.tap(find.byKey(const Key('removeReading')));
    await drain(tester);
    expect(find.text('Reading…'), findsNothing);
    expect(await jobs(tester, c), 0);
  });

  testWidgets('one without a total opens the form with what was read', (
    tester,
  ) async {
    final (c, _, told, id) = await start(
      tester,
      state: ReadingState.partial,
      draft: const ReceiptDraft(title: 'Blue Cup', description: '2 Latte'),
    );
    told.tapReading!(id);
    await drain(tester);
    expect(find.byType(AddEntryScreen), findsOneWidget);
    expect(find.text('Blue Cup'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('amount')), '185');
    await tester.tap(find.text('Save'));
    await drain(tester);
    final entry = (await read(tester, c)).single;
    expect((entry.title, entry.paid), ('Blue Cup', Money(18500, 'EGP')));
    expect(await jobs(tester, c), 0);
  });

  testWidgets('nothing read: try again, or type it', (tester) async {
    final (c, reader, _, _) = await start(tester, state: ReadingState.nothing);
    expect(find.text('1 to check'), findsOneWidget);
    await tester.tap(find.byType(InboxBanner));
    await drain(tester);
    expect(find.text('Sorry, unable to read it'), findsOneWidget);
    expect(find.byKey(const Key('typeReading')), findsOneWidget);
    await tester.tap(find.byKey(const Key('retryReading')));
    await drain(tester);
    expect(find.text('Reading…'), findsOneWidget);
    reader.answer.complete(ReceiptDraft(amount: Money(100, 'EGP')));
    await drain(tester);
    expect(await read(tester, c, pending: true), hasLength(1));
  });

  for (final arabic in [false, true]) {
    for (final state in [
      ReadingState.waiting,
      ReadingState.partial,
      ReadingState.nothing,
    ]) {
      testWidgets('the ${state.name} card fits a small phone at 1.3, '
          '${arabic ? 'RTL' : 'LTR'}', (tester) async {
        await start(tester, state: state, arabic: arabic, textScale: 1.3);
        await tester.ensureVisible(find.byType(InboxBanner));
        await tester.tap(find.byType(InboxBanner));
        await drain(tester);
        expect(find.byKey(const Key('removeReading')), findsOneWidget);
      });
    }
  }
}
