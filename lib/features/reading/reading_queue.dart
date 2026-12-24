import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:easy_localization/easy_localization.dart' show tr;
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/background_work.dart';
import '../../data/providers.dart';
import '../../data/reading_jobs_repository.dart';
import '../../domain/language_model.dart';
import '../../domain/message_reader.dart';
import '../../domain/calendar_day.dart';
import '../../domain/default_title.dart';
import '../../domain/entry.dart';
import '../../domain/quick_entry_parser.dart';
import '../../domain/receipt_reading.dart';
import '../entries/category_display.dart';
import '../entries/entries_providers.dart';
import '../entries/suggested_currency.dart';
import '../inbox/inbox_providers.dart';
import '../quick_entry/quick_entry.dart';
import '../reminders/reminders_providers.dart';
import '../models/model_controller.dart';
import 'receipt_reader.dart';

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

/// A message is asked about again only when the first time was cut off.
const _maxAsks = 2;

/// Reads the receipts handed over, one at a time and in order (ADR 0061), then
/// the Bank Messages that wait for the on-device model (ADR 0063). The
/// user never waits for it. Its words come from `tr`, not from a screen's
/// context: that screen may be gone by the time a read is done.
class ReadingQueue {
  ReadingQueue(this._ref);

  final Ref _ref;
  Future<void>? _running;
  bool _again = false;

  ReadingJobsRepository get _jobs => _ref.read(readingJobsRepositoryProvider);

  /// Saves [photo] and starts on it. It is done once the photo is safe, not
  /// once it is read.
  Future<void> add(Uint8List photo) async {
    await _jobs.add(photo, _ref.read(clockProvider)());
    run();
    // The first receipt is when "it's ready" first matters.
    try {
      await _ref.read(reminderSchedulerProvider).requestPermission();
    } on Object catch (e) {
      debugPrint('Asking for notifications failed: ${e.runtimeType}');
    }
  }

  Future<void> retry(String id) async {
    await _jobs.retry(id);
    run();
  }

  /// Reads all that wait. Safe to call again while it runs. It never throws.
  Future<void> run() {
    _again = true;
    return _running ??= _run();
  }

  Future<void> _run() async {
    final work = _ref.read(backgroundWorkProvider);
    var started = false;
    Future<void> goOnBehind(String notice) async {
      if (started) return;
      started = true;
      await work.start(tr(notice), channel: tr('reading.channel'));
    }

    try {
      while (_again) {
        _again = false;
        while (true) {
          final known = await _ref.readOnce(quickEntryContextProvider.future);
          if (known == null) return;
          final job = await _jobs.takeNext();
          if (job == null) break;
          await goOnBehind('reading.notice');
          await _read(job, known);
        }
        await _askAboutMessages(() => goOnBehind('reading.messageNotice'));
        // Before the next run can start and load it a second time.
        if (!_again) await _unload();
      }
    } on Object catch (e) {
      // Its type only: it may quote what was read.
      debugPrint('Reading failed: ${e.runtimeType}');
    } finally {
      if (_ref.mounted) _ref.read(readingNowProvider.notifier).set(null);
      if (started) await work.stop();
      await _unload();
      _running = null;
      // Handed over since the last look.
      if (_again && _ref.mounted) unawaited(run());
    }
  }

  LanguageModel? _model;

  Future<void> _unload() async {
    final model = _model;
    _model = null;
    try {
      await model?.unload();
    } on Object catch (e) {
      debugPrint('Unloading the model failed: ${e.runtimeType}');
    }
  }

  Future<bool> hasModel() async {
    try {
      return await _modelFile() != null;
    } on Object catch (e) {
      debugPrint('Looking for the model failed: ${e.runtimeType}');
      return false;
    }
  }

  /// With no model any longer, no message waits for it. A question on its way
  /// is not cut off, but its answer isn't used.
  Future<void> forgetMessages() =>
      _ref.read(reviewItemsRepositoryProvider).dropMessages();

  /// The on-device model, loaded by its first question and unloaded once
  /// nothing waits. Null with the beta off, and with no model on this phone.
  Future<LanguageModel?> _usable() async {
    final file = await _modelFile();
    return file == null
        ? null
        : _model ??= _ref.read(languageModelProvider)(file.path);
  }

  Future<File?> _modelFile() async => await _ref.read(modelBetaProvider.future)
      ? await _ref
            .read(modelStoreProvider)
            .installed(_ref.read(offeredModelProvider))
      : null;

  /// The Bank Messages the rules couldn't settle. What the model makes of one
  /// only ever joins its Review Item (ADR 0063). It stops for whatever came in
  /// meanwhile: a receipt goes first.
  Future<void> _askAboutMessages(Future<void> Function() goOnBehind) async {
    final items = _ref.read(reviewItemsRepositoryProvider);
    while (!_again) {
      final item = await items.takeMessage();
      if (item == null) return;
      if (!await hasModel()) return items.dropMessages();
      MessageSuggestion? suggestion;
      if (item.tries <= _maxAsks) {
        try {
          final model = (await _usable())!;
          await goOnBehind();
          suggestion = messageAnswer(
            await model.ask(messageQuestion(item.text), longest: 120),
            item.text,
          );
        } on Object catch (e) {
          // Its type only: it may quote the message.
          debugPrint('Asking the model failed: ${e.runtimeType}');
        }
      }
      await items.settle(item.id, await hasModel() ? suggestion : null);
    }
  }

  Future<void> _read(
    ({String id, int tries, Uint8List photo}) job,
    QuickEntryContext known,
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
              known.copyWith(today: today, awayCurrency: await _away()),
              onStep: (step) => now.set((id: id, step: step)),
              // Cut off once, perhaps by the model: the rules do it alone.
              model: job.tries == 1 ? await _usable() : null,
            );
      } on Object catch (e) {
        debugPrint('Reading a receipt failed: ${e.runtimeType}');
      }
    }
    // A day ahead of today was misread.
    if (draft?.day case final day? when day > today) {
      draft = draft!.withoutDay();
    }
    var state = draft == null ? ReadingState.nothing : ReadingState.partial;
    // Where the model read something else, the user picks.
    if (draft?.amount != null && draft?.other == null) {
      try {
        if (!await _savePending(id, draft!, known, today)) return;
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
            title: tr('reading.${readingWords(state, draft)}Title'),
            body: tr('reading.${readingWords(state, draft)}Body'),
          );
    } on Object catch (e) {
      debugPrint('Telling of a read failed: ${e.runtimeType}');
    }
  }

  /// What the phone's country or the Trip pays in, for a receipt that names no
  /// currency.
  Future<String?> _away() async {
    try {
      return (await _ref.readOnce(suggestedCurrencyProvider.future))?.currency;
    } on Object catch (e) {
      debugPrint('Finding the currency here failed: ${e.runtimeType}');
      return null;
    }
  }

  Future<bool> _savePending(
    String id,
    ReceiptDraft draft,
    QuickEntryContext known,
    CalendarDay today,
  ) async {
    final amount = draft.amount!, title = draft.title?.trim() ?? '';
    final categoryId = RuleQuickEntryParser.categoryOf(title, known);
    final category = categoryById(
      await _ref.readOnce(categoriesProvider.future),
      categoryId,
    )!;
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
          paidDate: draft.day ?? today,
          localTime: draft.time,
        );
  }
}

/// The words for how a receipt stands, under `reading.`.
String readingWords(ReadingState state, ReceiptDraft? draft) =>
    state == ReadingState.partial && draft?.other != null
    ? 'differs'
    : state.name;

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
