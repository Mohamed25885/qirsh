import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/core/background_work.dart';
import 'package:qirsh/data/database.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/data/reading_jobs_repository.dart';
import 'package:qirsh/data/review_items_repository.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/core/time_zones.dart';
import 'package:qirsh/domain/message_reader.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/ocr.dart';
import 'package:qirsh/domain/receipt_reading.dart';
import 'package:qirsh/features/inbox/inbox_providers.dart';
import 'package:qirsh/features/models/model_controller.dart';
import 'package:qirsh/features/reading/reading_queue.dart';
import 'package:qirsh/features/reading/receipt_reader.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';
import '../model_helpers.dart';

/// Every receipt and message here is invented.
class PageOcr implements OcrEngine {
  PageOcr(this.rows);

  final List<String> rows;

  @override
  Future<List<List<OcrLine>>> read(Uint8List photo) async => [
    [
      for (final (i, text) in rows.indexed)
        (
          x: 100,
          y: 40.0 * i,
          width: 200,
          height: i == 0 ? 30 : 20,
          slope: 0,
          text: text,
        ),
    ],
  ];
}

void main() {
  late Directory phone;

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    phone = Directory.systemTemp.createTempSync('qirsh_model_reading');
    addTearDown(() => phone.deleteSync(recursive: true));
  });

  Future<ProviderContainer> start(
    FakeLanguageModel model, {
    bool beta = true,
    bool installed = true,
    List<String> rows = const [
      'BLUE CUP',
      '11/12/2026',
      'Latte 70.00',
      'Total EGP 79.80',
    ],
  }) async {
    if (installed) installInto(phone);
    final c = makeContainer(
      clock: FakeClock()..now = DateTime(2026, 12, 23, 18),
      overrides: [
        ...modelOn(phone, model),
        receiptReaderProvider.overrideWithValue(
          OcrReceiptReader(PageOcr(rows)),
        ),
      ],
    );
    await c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP');
    await c.read(modelBetaProvider.future);
    await c.read(modelBetaProvider.notifier).set(beta);
    return c;
  }

  group('a receipt', () {
    Future<ReadingJob?> read(ProviderContainer c, {int cutOff = 0}) async {
      final jobs = c.read(readingJobsRepositoryProvider);
      await jobs.add(Uint8List(1), DateTime(2026, 12, 23));
      for (var i = 0; i < cutOff; i++) {
        await jobs.takeNext();
      }
      await c.read(readingQueueProvider).run();
      return (await jobs.watch().first).firstOrNull;
    }

    Future<int> pending(ProviderContainer c) async =>
        (await c.read(entriesRepositoryProvider).watchPending().first).length;

    test('the model agrees: a Pending Entry, and it is unloaded', () async {
      final model = FakeLanguageModel(
        '{"total":"79.80","date":"11/12/2026","shop":"Blue Cup"}',
      );
      final c = await start(model);
      expect(await read(c), isNull);
      expect(await pending(c), 1);
      expect(model.asked.single, contains('Total EGP 79.80'));
      expect(model.unloads, 1);
    });

    test('it read another total: the user picks', () async {
      final c = await start(FakeLanguageModel('{"total":"70.00"}'));
      final job = (await read(c))!;
      expect(job.state, ReadingState.partial);
      expect(job.draft.amount, Money(7980, 'EGP'));
      expect(job.draft.other!.amount, Money(7000, 'EGP'));
      expect(job.draft.other!.title, isNull);
      expect(await pending(c), 0);
    });

    test('it fails: what the rules read stands', () async {
      final model = FakeLanguageModel();
      final c = await start(model);
      expect(await read(c), isNull);
      expect(await pending(c), 1);
      expect(model.unloads, 1);
    });

    test('cut off once: the rules do it alone', () async {
      final model = FakeLanguageModel('{"total":"70.00"}');
      final c = await start(model);
      expect(await read(c, cutOff: 1), isNull);
      expect(model.asked, isEmpty);
    });

    for (final (why, beta, installed) in [
      ('with the beta off', false, true),
      ('with no model on the phone', true, false),
    ]) {
      test('$why it is never asked', () async {
        final model = FakeLanguageModel('{"total":"70.00"}');
        final c = await start(model, beta: beta, installed: installed);
        expect(await read(c), isNull);
        expect(await pending(c), 1);
        expect(model.asked, isEmpty);
        expect(model.unloads, 0);
      });
    }
  });

  group('a Bank Message', () {
    const text = 'Nile Bank: EGP 640.00 Green Market';

    Future<List<ReviewItem>> items(ProviderContainer c) =>
        c.read(reviewItemsRepositoryProvider).watch().first;

    /// Nothing is asked before the test runs the queue.
    Future<void> wait(ProviderContainer c, [String text = text]) => c
        .read(reviewItemsRepositoryProvider)
        .add(
          UnclearMessage(
            reason: ReviewReason.kind,
            day: CalendarDay(2026, 12, 23),
          ),
          LocalMoment(CalendarDay(2026, 12, 23), null),
          text: text,
        );

    test('its text waits, is read, and is deleted', () async {
      final model = FakeLanguageModel(
        '{"kind":"expense","amount":"640.00","currency":"EGP","shop":"Green Market"}',
      );
      final c = await start(model);
      await wait(c);
      expect((await items(c)).single.message, text);
      await c.read(readingQueueProvider).run();
      final item = (await items(c)).single;
      expect(item.message, isNull);
      expect(item.suggestion, (
        kind: MessageKind.expense,
        amount: Money(64000, 'EGP'),
        title: 'Green Market',
      ));
      expect(model.unloads, 1);
      expect((c.read(backgroundWorkProvider) as FakeBackgroundWork).calls, [
        'start',
        'stop',
      ]);
      // Only a suggestion: nothing is booked.
      expect(
        await c.read(entriesRepositoryProvider).watchPending().first,
        isEmpty,
      );
    });

    test('an answer that says nothing, or none, deletes it too', () async {
      for (final answer in ['I cannot help', null]) {
        final c = await start(FakeLanguageModel(answer));
        await wait(c);
        await c.read(readingQueueProvider).run();
        final item = (await items(c)).single;
        expect((item.message, item.suggestion), (null, null));
      }
    });

    test('one that cut Qirsh off twice is given up', () async {
      final model = FakeLanguageModel('{"kind":"expense"}');
      final c = await start(model);
      await wait(c);
      final repository = c.read(reviewItemsRepositoryProvider);
      await repository.takeMessage();
      await repository.takeMessage();
      await c.read(readingQueueProvider).run();
      expect(model.asked, isEmpty);
      expect((await items(c)).single.message, isNull);
    });

    test('with no model left, no text waits', () async {
      final c = await start(FakeLanguageModel('{}'), beta: false);
      await wait(c);
      await wait(c, 'another');
      await c.read(readingQueueProvider).run();
      expect((await items(c)).map((i) => i.message), [null, null]);
    });

    test('the beta turned off meanwhile: the answer is not used', () async {
      final model = FakeLanguageModel('{"kind":"expense"}');
      final c = await start(model);
      await wait(c);
      await wait(c);
      model.meanwhile = () async {
        await c.read(modelBetaProvider.notifier).set(false);
        await c.read(readingQueueProvider).forgetMessages();
      };
      await c.read(readingQueueProvider).run();
      expect(model.asked, hasLength(1));
      expect(
        [for (final i in await items(c)) (i.message, i.suggestion)],
        [(null, null), (null, null)],
      );
      expect(model.unloads, 1);
    });

    test('a receipt handed over meanwhile goes first', () async {
      final model = FakeLanguageModel('{}');
      final c = await start(model);
      await wait(c);
      await wait(c);
      model.meanwhile = () async {
        if (model.asked.length > 1) return;
        await c
            .read(readingJobsRepositoryProvider)
            .add(Uint8List(1), DateTime(2026, 12, 23));
        c.read(readingQueueProvider).run().ignore();
      };
      await c.read(readingQueueProvider).run();
      expect(
        [for (final q in model.asked) q.contains('receipt')],
        [false, true, false],
      );
      expect(model.unloads, 1);
    });

    test('an import keeps the text only for a model', () async {
      const unclear = 'Your account: EGP 640.00 Green Market';
      final model = FakeLanguageModel('{"kind":"expense"}');
      final c = await start(model);
      await c.read(textImporterProvider).importMessage(unclear, (k) => k);
      await c.read(readingQueueProvider).run();
      expect(model.asked.single, contains(unclear));
      expect((await items(c)).single.suggestedKind, MessageKind.expense);

      final off = await start(FakeLanguageModel('{}'), beta: false);
      await off.read(textImporterProvider).importMessage(unclear, (k) => k);
      expect((await items(off)).single.message, isNull);
    });
  });
}
