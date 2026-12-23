import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/background_work.dart';
import '../../data/providers.dart';
import '../../data/reading_jobs_repository.dart';
import '../../domain/calendar_day.dart';
import '../../domain/default_title.dart';
import '../../domain/entry.dart';
import '../../domain/quick_entry_parser.dart';
import '../../domain/receipt_reading.dart';
import '../entries/category_display.dart';
import '../entries/entries_providers.dart';
import '../inbox/inbox_providers.dart';
import '../quick_entry/quick_entry.dart';
import '../reminders/reminders_providers.dart';

/// What reads receipts. The one place that names it (#71 brings the first).
final receiptReaderProvider = Provider<ReceiptReader>(
  (_) => throw UnimplementedError('No receipt reader yet (#71)'),
);

/// The receipts still being read, or that need the user, live.
final readingJobsProvider = StreamProvider<List<ReadingJob>>(
  (ref) => ref.watch(readingJobsRepositoryProvider).watch(),
);

/// Which job is being read right now, and its step.
final readingNowProvider =
    NotifierProvider<ReadingNow, ({String id, ReadingStep? step})?>(
      ReadingNow.new,
    );

class ReadingNow extends Notifier<({String id, ReadingStep? step})?> {
  @override
  ({String id, ReadingStep? step})? build() => null;

  void set(({String id, ReadingStep? step})? now) => state = now;
}

/// A job the app didn't survive this many times is given up: reading it again
/// would close the app at every start.
const _maxTries = 3;

/// Reads the receipts handed over, one at a time and in order (ADR 0061). The
/// user never waits for it.
class ReadingQueue {
  ReadingQueue(this._ref);

  final Ref _ref;
  Future<void>? _running;
  bool _again = false;

  ReadingJobsRepository get _jobs => _ref.read(readingJobsRepositoryProvider);

  /// Saves [photo] and starts on it. It is done once the photo is safe, not
  /// once it is read.
  Future<void> add(Uint8List photo, Translate tr) async {
    await _jobs.add(photo, _ref.read(clockProvider)());
    run(tr);
    // The first receipt is when "it's ready" first matters.
    try {
      await _ref.read(reminderSchedulerProvider).requestPermission();
    } on Object catch (e) {
      debugPrint('Asking for notifications failed: ${e.runtimeType}');
    }
  }

  Future<void> retry(String id, Translate tr) async {
    await _jobs.retry(id);
    run(tr);
  }

  /// Reads all that wait. Safe to call again while it runs. It never throws.
  Future<void> run(Translate tr) {
    _again = true;
    return _running ??= _run(tr);
  }

  Future<void> _run(Translate tr) async {
    final work = _ref.read(backgroundWorkProvider);
    var started = false;
    try {
      while (_again) {
        _again = false;
        final known = await _ref.now(quickEntryContextProvider.future);
        if (known == null) return;
        while (true) {
          final job = await _jobs.takeNext();
          if (job == null) break;
          if (!started) {
            started = true;
            await work.start(tr('reading.notice'));
          }
          await _read(job, known, tr);
        }
      }
    } on Object catch (e) {
      // Its type only: it may quote what was read.
      debugPrint('Reading failed: ${e.runtimeType}');
    } finally {
      _running = null;
      _ref.read(readingNowProvider.notifier).set(null);
      if (started) await work.stop();
    }
  }

  Future<void> _read(
    ({String id, int tries, Uint8List photo}) job,
    QuickEntryContext known,
    Translate tr,
  ) async {
    final id = job.id, now = _ref.read(readingNowProvider.notifier);
    now.set((id: id, step: null));
    final today = CalendarDay.of(_ref.read(clockProvider)());
    ReceiptDraft? draft;
    if (job.tries <= _maxTries) {
      try {
        draft = await _ref
            .read(receiptReaderProvider)
            .read(
              job.photo,
              known.copyWith(today: today),
              onStep: (step) => now.set((id: id, step: step)),
            );
      } on Object catch (e) {
        debugPrint('Reading a receipt failed: ${e.runtimeType}');
      }
    }
    var state = draft == null ? ReadingState.nothing : ReadingState.partial;
    if (draft?.amount != null) {
      try {
        if (!await _savePending(id, draft!, known, today, tr)) return;
        state = ReadingState.done;
      } on Object catch (e) {
        // No rate to convert it with, say: the user settles it in the form.
        debugPrint('Saving a receipt failed: ${e.runtimeType}');
      }
    }
    // Cancelled while it was being read: there is nothing to tell.
    if (state != ReadingState.done && !await _jobs.finish(id, state, draft)) {
      return;
    }
    try {
      await _ref
          .read(reminderSchedulerProvider)
          .showReading(
            id,
            title: tr('reading.${state.name}Title'),
            body: tr('reading.${state.name}Body'),
          );
    } on Object catch (e) {
      debugPrint('Telling of a read failed: ${e.runtimeType}');
    }
  }

  Future<bool> _savePending(
    String id,
    ReceiptDraft draft,
    QuickEntryContext known,
    CalendarDay today,
    Translate tr,
  ) async {
    final amount = draft.amount!, title = draft.title?.trim() ?? '';
    final categoryId = RuleQuickEntryParser.categoryOf(title, known);
    final category = categoryById(
      await _ref.now(categoriesProvider.future),
      categoryId,
    )!;
    // A misread day ahead of today would hide it from the Inbox until then.
    final day = draft.day == null || draft.day! > today ? null : draft.day;
    return _ref
        .read(entriesRepositoryProvider)
        .logRead(
          id: id,
          title: title.isNotEmpty
              ? title
              : defaultTitle(
                  type: EntryType.expense,
                  categoryLabel: categoryLabelWith(tr, category),
                  tr: tr,
                ),
          description: draft.description,
          // A receipt seldom says which Account paid; cash, until the user
          // says otherwise.
          accountId: await _ref
              .read(accountsRepositoryProvider)
              .cashFor(amount.currency),
          amount: amount,
          categoryId: category.id,
          paidDate: day ?? today,
          localTime: day == null ? null : draft.time,
        );
  }
}

final readingQueueProvider = Provider(ReadingQueue.new);

/// Drops a receipt's photo as soon as its Entry stops waiting.
final readingSweepProvider = Provider<void>((ref) {
  final jobs = ref.watch(readingJobsRepositoryProvider);
  Future<void> sweep([void _]) => jobs.sweep().catchError(
    (Object e) => debugPrint('Sweeping photos failed: ${e.runtimeType}'),
  );
  final sub = jobs.entriesChanged().listen(sweep);
  ref.onDispose(sub.cancel);
  sweep();
});
