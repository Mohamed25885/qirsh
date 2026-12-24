import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/core/background_work.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/quick_entry_parser.dart';
import 'package:qirsh/domain/language_model.dart';
import 'package:qirsh/domain/receipt_reading.dart';
import 'package:qirsh/features/reading/reading_queue.dart';
import 'package:qirsh/features/reading/receipt_reader.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';

final photo = Uint8List.fromList([1, 2, 3]);

final coffee = ReceiptDraft(
  title: 'Blue Cup',
  description: '2 Latte',
  amount: Money(18500, 'EGP'),
  day: CalendarDay(2026, 12, 11),
);

/// Answers only when the test says so.
class FakeReader implements ReceiptReader {
  final asked = <Completer<ReceiptDraft?>>[];
  final steps = <void Function(ReadingStep)>[];

  @override
  Future<ReceiptDraft?> read(
    Uint8List photo,
    QuickEntryContext known, {
    required void Function(ReadingStep step) onStep,
    LanguageModel? model,
  }) {
    steps.add(onStep);
    asked.add(Completer());
    return asked.last.future;
  }
}

Future<(ProviderContainer, FakeReader)> start({
  FakeReminderScheduler? reminders,
}) async {
  final reader = FakeReader();
  final c = makeContainer(
    reminders: reminders,
    overrides: [receiptReaderProvider.overrideWithValue(reader)],
  );
  await c
      .read(settingsRepositoryProvider)
      .completeOnboarding(defaultCurrency: 'EGP');
  return (c, reader);
}

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  Future<int> photos(ProviderContainer c) async =>
      (await c
              .read(databaseProvider)
              .select(c.read(databaseProvider).readingJobs)
              .get())
          .length;
  Future<List<ReadingState>> states(ProviderContainer c) async => [
    for (final j in await c.read(readingJobsRepositoryProvider).watch().first)
      j.state,
  ];

  test('a receipt becomes one Pending Expense with the job\'s id', () async {
    final told = FakeReminderScheduler();
    final (c, reader) = await start(reminders: told);
    final queue = c.read(readingQueueProvider);
    await queue.add(photo);
    expect(await states(c), [ReadingState.waiting]);
    final job =
        (await c.read(readingJobsRepositoryProvider).watch().first).single;

    final done = queue.run();
    await until(() => reader.asked.length == 1);
    expect(c.read(readingNowProvider), (id: job.id, step: null));
    reader.steps.single(ReadingStep.readingTotal);
    expect(c.read(readingNowProvider)!.step, ReadingStep.readingTotal);
    reader.asked.single.complete(coffee);
    await done;

    final entry =
        (await c.read(entriesRepositoryProvider).watchPending().first).single;
    expect((entry.id, entry.title), (job.id, 'Blue Cup'));
    expect(entry.paid, Money(18500, 'EGP'));
    expect(entry.paidDate, CalendarDay(2026, 12, 11));
    expect(await states(c), isEmpty);
    expect(told.readings[job.id]!.title, 'reading.doneTitle');
    expect(c.read(readingNowProvider), isNull);
    expect((c.read(backgroundWorkProvider) as FakeBackgroundWork).calls, [
      'start',
      'stop',
    ]);
  });

  test('they are read one at a time, in order', () async {
    final (c, reader) = await start();
    final queue = c.read(readingQueueProvider);
    await queue.add(photo);
    await queue.add(photo);
    final done = queue.run();
    await until(() => reader.asked.length == 1);
    await pumpEventQueue();
    expect(reader.asked, hasLength(1));
    reader.asked[0].complete(coffee);
    await until(() => reader.asked.length == 2);
    reader.asked[1].complete(null);
    await done;
    expect(await states(c), [ReadingState.nothing]);
  });

  test('one without a total waits for the user, with what was read', () async {
    final told = FakeReminderScheduler();
    final (c, reader) = await start(reminders: told);
    final queue = c.read(readingQueueProvider);
    await queue.add(photo);
    final done = queue.run();
    await until(() => reader.asked.isNotEmpty);
    reader.asked.single.complete(const ReceiptDraft(title: 'Blue Cup'));
    await done;
    final job =
        (await c.read(readingJobsRepositoryProvider).watch().first).single;
    expect((job.state, job.draft.title), (ReadingState.partial, 'Blue Cup'));
    expect(
      await c.read(entriesRepositoryProvider).watchPending().first,
      isEmpty,
    );
    expect(told.readings[job.id]!.title, 'reading.partialTitle');
  });

  test(
    'a reader that fails says nothing was read, and can try again',
    () async {
      final (c, reader) = await start();
      final queue = c.read(readingQueueProvider);
      await queue.add(photo);
      var done = queue.run();
      await until(() => reader.asked.isNotEmpty);
      reader.asked.single.completeError(StateError('broken'));
      await done;
      expect(await states(c), [ReadingState.nothing]);

      final job =
          (await c.read(readingJobsRepositoryProvider).watch().first).single;
      await queue.retry(job.id);
      done = queue.run();
      await until(() => reader.asked.length == 2);
      reader.asked[1].complete(coffee);
      await done;
      expect(
        await c.read(entriesRepositoryProvider).watchPending().first,
        hasLength(1),
      );
    },
  );

  test('cancelled while it is read: no Entry, no photo, no notice', () async {
    final told = FakeReminderScheduler();
    final (c, reader) = await start(reminders: told);
    final queue = c.read(readingQueueProvider);
    await queue.add(photo);
    final done = queue.run();
    await until(() => reader.asked.isNotEmpty);
    final jobs = c.read(readingJobsRepositoryProvider);
    await jobs.remove((await jobs.watch().first).single.id);
    reader.asked.single.complete(coffee);
    await done;
    expect(
      await c.read(entriesRepositoryProvider).watchPending().first,
      isEmpty,
    );
    expect(await photos(c), 0);
    expect(told.readings, isEmpty);
  });

  test('one cut off half-way starts again and makes one Entry', () async {
    final (c, reader) = await start();
    final jobs = c.read(readingJobsRepositoryProvider);
    await jobs.add(photo, DateTime.utc(2026, 12, 12));
    // The app was closed while it was being read.
    final cut = await jobs.takeNext();
    final done = c.read(readingQueueProvider).run();
    await until(() => reader.asked.isNotEmpty);
    reader.asked.single.complete(coffee);
    await done;
    final entries = await c
        .read(entriesRepositoryProvider)
        .watchPending()
        .first;
    expect([for (final e in entries) e.id], [cut!.id]);
  });

  test('one that closed the app three times is given up', () async {
    final (c, reader) = await start();
    final jobs = c.read(readingJobsRepositoryProvider);
    await jobs.add(photo, DateTime.utc(2026, 12, 12));
    for (var i = 0; i < 3; i++) {
      await jobs.takeNext();
    }
    await c.read(readingQueueProvider).run();
    expect(reader.asked, isEmpty);
    expect(await states(c), [ReadingState.nothing]);
  });

  test('a misread day is not offered in the form either', () async {
    final (c, reader) = await start();
    final queue = c.read(readingQueueProvider);
    await queue.add(photo);
    final done = queue.run();
    await until(() => reader.asked.isNotEmpty);
    reader.asked.single.complete(
      ReceiptDraft(title: 'Blue Cup', day: CalendarDay(2062, 1, 1)),
    );
    await done;
    final job =
        (await c.read(readingJobsRepositoryProvider).watch().first).single;
    expect((job.draft.title, job.draft.day), ('Blue Cup', null));
  });

  test('a day ahead of today was misread: today stands in', () async {
    final (c, reader) = await start();
    final queue = c.read(readingQueueProvider);
    await queue.add(photo);
    final done = queue.run();
    await until(() => reader.asked.isNotEmpty);
    reader.asked.single.complete(
      ReceiptDraft(amount: Money(100, 'EGP'), day: CalendarDay(2062, 1, 1)),
    );
    await done;
    final entry =
        (await c.read(entriesRepositoryProvider).watchPending().first).single;
    expect(entry.paidDate, CalendarDay(2026, 12, 12));
  });

  for (final confirm in [true, false]) {
    test('no photo is left after ${confirm ? 'confirm' : 'discard'}', () async {
      final (c, reader) = await start();
      c.listen(readingSweepProvider, (_, _) {});
      final queue = c.read(readingQueueProvider);
      await queue.add(photo);
      final done = queue.run();
      await until(() => reader.asked.isNotEmpty);
      reader.asked.single.complete(coffee);
      await done;
      await pumpEventQueue();
      expect(await photos(c), 1, reason: 'kept while it is Pending');
      final entries = c.read(entriesRepositoryProvider);
      final id = (await entries.watchPending().first).single.id;
      confirm ? await entries.confirm(id) : await entries.discard(id);
      await pumpEventQueue();
      expect(await photos(c), 0);
    });
  }
}

/// Lets the queue go on until [ready].
Future<void> until(bool Function() ready) async {
  for (var i = 0; i < 100 && !ready(); i++) {
    await pumpEventQueue();
  }
  expect(ready(), isTrue);
}
