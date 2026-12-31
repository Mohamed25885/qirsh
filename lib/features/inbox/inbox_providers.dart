import 'dart:async';

import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

import '../../core/device_preferences.dart';
import '../../core/time_zones.dart';
import '../../data/database.dart';
import '../../data/providers.dart';
import '../../data/rate_source.dart';
import '../../data/tables.dart';
import '../../domain/bank_wording.dart';
import '../../domain/calendar_day.dart';
import '../../domain/default_title.dart';
import '../../domain/entry.dart';
import '../../domain/entry_item.dart';
import '../../domain/import_link.dart';
import '../../domain/message_reader.dart';
import '../../domain/possible_duplicate.dart';
import '../../domain/quick_entry_parser.dart';
import '../entries/category_display.dart';
import '../entries/entries_providers.dart';
import '../entries/local_time_row.dart';
import '../entries/suggested_currency.dart';
import '../quick_entry/quick_entry.dart';
import '../reading/reading_queue.dart';

/// The Inbox: Pending Entries, live (ADR 0022), whose Paid Date has come.
/// A Pending one an edit moved ahead of today waits until its day
/// (ADR 0023); the app refreshes this when it comes back to the foreground.
final pendingEntriesProvider = StreamProvider<List<EntryItem>>(
  (ref) => _dueNow(ref),
);

/// The pairs of Entries the user said are not duplicates. This phone's only
/// (ADR 0060).
final _keptBothProvider =
    AsyncNotifierProvider<PhonePreference<Set<String>>, Set<String>>(
      () => PhonePreference(
        'keptBoth',
        const {},
        decode: (saved) => {...(jsonDecode(saved as String) as List).cast()},
        encode: (pairs) => jsonEncode([...pairs]),
      ),
    );

String _pair(String a, String b) => a.compareTo(b) < 0 ? '$a $b' : '$b $a';

/// Takes the flag off both [entry] and [other], for good. Pairs with neither
/// in the Inbox any more are forgotten.
Future<void> keepBoth(WidgetRef ref, EntryItem entry, EntryItem other) {
  final waiting = {
    for (final e in ref.read(pendingEntriesProvider).value ?? <EntryItem>[])
      e.id,
  };
  return ref.read(_keptBothProvider.notifier).set({
    for (final pair in ref.read(_keptBothProvider).value ?? <String>{})
      if (pair.split(' ').any(waiting.contains)) pair,
    _pair(entry.id, other.id),
  });
}

/// The Possible Duplicates in the Inbox: a Pending Entry's id, and the Entry
/// it looks like.
final duplicatesProvider = Provider.autoDispose<Map<String, EntryItem>>((ref) {
  final kept = ref.watch(_keptBothProvider).value;
  if (kept == null) return const {};
  final pending = ref.watch(pendingEntriesProvider).value ?? const [];
  final others = [...?ref.watch(entryItemsProvider).value, ...pending];
  return {
    for (final e in pending)
      e.id: ?possibleDuplicate(
        e,
        others.where((o) => !kept.contains(_pair(e.id, o.id))),
      ),
  };
});

/// How many Entries are in the Inbox: its badge and Home's banner.
final pendingCountProvider = StreamProvider<int>(
  (ref) => _dueNow(ref).map((items) => items.length),
);

/// How many of them are Paybacks: Home's banner says those on their own.
final pendingPaybacksProvider = Provider<int>(
  (ref) => (ref.watch(pendingEntriesProvider).value ?? const [])
      .where((e) => e.isPayback)
      .length,
);

Stream<List<EntryItem>> _dueNow(Ref ref) =>
    ref.watch(entriesRepositoryProvider).watchPending().map((items) {
      final today = CalendarDay.of(ref.read(clockProvider)());
      return [
        for (final e in items)
          if (e.paidDate <= today) e,
      ];
    });

/// What came of an import: a Pending Entry ([added]), a Review Item
/// ([review]), or nothing.
enum ImportResult { added, review, unreadable, notReady, failed }

/// What the user taught Qirsh about how their banks write, by its id.
final bankWordingsProvider = StreamProvider<Map<String, BankWording>>(
  (ref) => ref.watch(savedAnswersRepositoryProvider).watchWordings(),
);

/// The Review Items waiting in the Inbox (ADR 0052), live.
final reviewItemsProvider = StreamProvider<List<ReviewItem>>(
  (ref) => ref.watch(reviewItemsRepositoryProvider).watch(),
);

/// Everything that waits in the Inbox, by id: Pending Entries with the Paybacks,
/// Review Items and receipts. Null until all of them have loaded.
final inboxIdsProvider = Provider<Set<String>?>((ref) {
  final pending = ref.watch(pendingEntriesProvider);
  final reviews = ref.watch(reviewItemsProvider);
  final reading = ref.watch(readingJobsProvider);
  if (!pending.hasValue || !reviews.hasValue || !reading.hasValue) return null;
  return {
    for (final e in pending.requireValue) e.id,
    for (final r in reviews.requireValue) r.id,
    for (final j in reading.requireValue) j.id,
  };
});

/// Reads Bank Messages. The one place the rules are named, so a model can be
/// added behind them later (ADR 0052).
final messageReaderProvider = Provider<MessageReader>(
  (_) => const RuleMessageReader(),
);

extension ReadOnce on Ref {
  /// What [provider] says now, listened to meanwhile: nothing on screen may be
  /// watching it, and an unwatched stream never answers.
  Future<T> readOnce<T>(ProviderListenable<Future<T>> provider) async {
    final sub = container.listen(provider, (_, _) {});
    try {
      return await sub.read();
    } finally {
      sub.close();
    }
  }

  /// What the phone's country or the Trip pays in, for a receipt or a typed
  /// line that names no currency.
  Future<String?> awayCurrency() async {
    try {
      return (await readOnce(suggestedCurrencyProvider.future))?.currency;
    } on Object catch (e) {
      debugPrint('Finding the currency here failed: ${e.runtimeType}');
      return null;
    }
  }
}

/// Turns text from outside into a Pending Entry or a Review Item, however it arrived: shared,
/// opened as a `qirsh://` link (ADR 0022), or an SMS. A bank's
/// message goes to the [MessageReader], a typed line to quick entry's parser.
/// It never confirms and never throws. Only a text that waits for the on-device
/// model is kept, until it is read (ADR 0063).
class TextImporter {
  TextImporter(this._ref);

  final Ref _ref;

  /// [tr] names a default Title in the user's language.
  Future<ImportResult> importLink(Uri link, Translate tr) async {
    final text = importTextFromLink(link);
    return text == null ? ImportResult.unreadable : await importText(text, tr);
  }

  Future<ImportResult> importText(String raw, Translate tr) async {
    final text = cleanImportText(raw);
    if (text == null) return ImportResult.unreadable;
    if (isBankMessage(text)) return importMessage(text, tr);
    try {
      final known = await _ref.readOnce(quickEntryContextProvider.future);
      if (known == null) return ImportResult.notReady;
      final today = CalendarDay.of(_ref.read(clockProvider)());
      final parsed = _ref
          .read(quickEntryParserProvider)
          .parse(text, known.copyWith(today: today));
      if (parsed == null) return ImportResult.unreadable;
      // The typed words name it; with none, its Category does (ADR 0027).
      var title = parsed.title;
      if (title.isEmpty) {
        final categories = await _ref.readOnce(categoriesProvider.future);
        final category = categories
            .where((c) => c.id == parsed.categoryId)
            .firstOrNull;
        title = defaultTitle(
          type: EntryType.expense,
          categoryLabel: category == null
              ? null
              : categoryLabelWith(tr, category),
          tr: tr,
        );
      }
      // shortcut: a foreign amount on a bank or card with no rate to hand fails
      // here, until a Pending Entry can wait for its conversion rate too.
      await _ref
          .read(entriesRepositoryProvider)
          .logPendingExpense(
            title: title,
            accountId:
                parsed.accountId ??
                await _ref
                    .read(accountsRepositoryProvider)
                    .cashFor(parsed.amount.currency),
            amount: parsed.amount,
            categoryId: parsed.categoryId,
            paidDate: parsed.paidDate,
          );
      return ImportResult.added;
    } on Object catch (error) {
      // Its type only: it may quote the text.
      debugPrint('Import failed: ${error.runtimeType}');
      return ImportResult.failed;
    }
  }

  /// Keeps a line the user typed outside Qirsh [at] that time, under [id]
  /// (ADR 0067): a Pending Expense, or a Review Item when it has no amount or
  /// no words, is too long, or can't be saved. [ImportResult.unreadable] means it was blank.
  Future<ImportResult> importTyped(
    String raw, {
    required String id,
    required DateTime at,
  }) async {
    try {
      final text = cleanTypedLine(raw);
      if (text.isEmpty) return ImportResult.unreadable;
      final known = await _ref.readOnce(quickEntryContextProvider.future);
      if (known == null) return ImportResult.notReady;
      final zone = await _ref.read(locationSourceProvider).timeZone();
      final typed = momentOnPhone(at, zone);
      final parsed = text.length > maxImportText
          ? null
          : _ref
                .read(quickEntryParserProvider)
                .parse(
                  text,
                  known.copyWith(
                    today: typed.day,
                    awayCurrency: await _ref.awayCurrency(),
                  ),
                );
      if (parsed != null && parsed.title.isNotEmpty) {
        try {
          await _ref
              .read(entriesRepositoryProvider)
              .logPendingExpense(
                id: id,
                title: parsed.title,
                accountId:
                    parsed.accountId ??
                    await _ref
                        .read(accountsRepositoryProvider)
                        .cashFor(parsed.amount.currency),
                amount: parsed.amount,
                categoryId: parsed.categoryId,
                paidDate: parsed.paidDate,
                localTime: parsed.paidDate == typed.day ? typed.time : null,
              );
          return ImportResult.added;
        } on Object catch (error) {
          // No rate to convert it with, say: the user finishes it.
          debugPrint('A line was not added: ${error.runtimeType}');
        }
      }
      await _ref
          .read(reviewItemsRepositoryProvider)
          .addTyped(
            id,
            typed,
            day: parsed?.paidDate ?? typed.day,
            words: parsed == null
                ? text
                : parsed.title.isEmpty
                ? null
                : parsed.title,
            amount: parsed?.amount,
            accountId: parsed?.accountId,
          );
      return ImportResult.review;
    } on Object catch (error) {
      debugPrint('Import failed: ${error.runtimeType}');
      return ImportResult.failed;
    }
  }

  /// Reads one Bank Message, which came [at] (now, if not given) from
  /// [sender]. A clear one becomes a Pending Entry, an unclear one a Review
  /// Item; [ImportResult.unreadable] means there was nothing to show.
  Future<ImportResult> importMessage(
    String raw,
    Translate tr, {
    DateTime? at,
    String? sender,
  }) async {
    try {
      final known = await _ref.readOnce(quickEntryContextProvider.future);
      if (known == null) return ImportResult.notReady;
      final zone = await _ref.read(locationSourceProvider).timeZone();
      final came = momentOnPhone(at ?? _ref.read(clockProvider)(), zone);
      final text = cleanImportText(raw);
      final reading = _ref
          .read(messageReaderProvider)
          .read(text ?? raw, known.copyWith(today: came.day), sender: sender);
      switch (reading) {
        case NotMoney():
          return ImportResult.unreadable;
        // Over the cap, or with control characters: not to be trusted
        // (ADR 0022), and not to be lost.
        case _ when text == null:
          return await _review(
            UnclearMessage(reason: ReviewReason.amount, day: came.day),
            came,
          );
        case UnclearMessage():
          final wording = reading.reason == ReviewReason.kind
              ? _wordingOf(text, sender)
              : null;
          if (await _addLearned(reading, wording, known, came, tr)) {
            return ImportResult.added;
          }
          return await _review(reading, came, text, wording);
        case MessageDraft():
          try {
            await _savePending(reading, came, tr);
            return ImportResult.added;
          } on Object catch (e) {
            // No rate to convert it with, or an Account that has just gone:
            // the user settles it.
            return await _review(
              UnclearMessage(
                reason: e is RateUnavailableException
                    ? ReviewReason.currency
                    : ReviewReason.account,
                day: reading.day,
                kind: reading.kind,
                amount: reading.amount,
                accountId: reading.accountId,
              ),
              came,
            );
          }
      }
    } on Object catch (error) {
      debugPrint('Import failed: ${error.runtimeType}');
      return ImportResult.failed;
    }
  }

  /// The id of how [text] is written. Another bank can mean something else by
  /// the same words, so it is the [sender]'s own.
  static String? _wordingOf(String text, String? sender) {
    final wording = bankWording(text);
    return wording == null
        ? null
        : stableId(
            'bankWording/${normaliseKeyword(sender?.trim() ?? '')}/$wording',
          );
  }

  /// Makes a Pending Entry of a message that is written in a way the user has
  /// taught Qirsh (ADR 0066). One that was no transaction is still shown.
  Future<bool> _addLearned(
    UnclearMessage message,
    String? wording,
    QuickEntryContext known,
    LocalMoment came,
    Translate tr,
  ) async {
    if (wording == null) return false;
    final answers = _ref.read(savedAnswersRepositoryProvider);
    final kind = (await answers.learnedWording(wording))?.kind;
    final UnclearMessage(:amount, :accountId) = message;
    final account = known.accounts.where((a) => a.id == accountId).firstOrNull;
    if (kind == null ||
        // Which Account paid the card is never in the message.
        kind == MessageKind.cardPayment ||
        amount == null ||
        account == null ||
        kind != MessageKind.expense && amount.currency != account.currency) {
      return false;
    }
    try {
      final id = await _savePending(
        MessageDraft(
          kind: kind,
          amount: amount,
          accountId: account.id,
          day: message.day,
          categoryId: known.categoryIds['other'],
        ),
        came,
        tr,
      );
      await answers.madeEntry(wording, id);
      return true;
    } on Object catch (error) {
      // No rate, say: the user settles it.
      debugPrint('A learned wording was not used: ${error.runtimeType}');
      return false;
    }
  }

  /// [text] waits encrypted for the on-device model, if there is one, and is
  /// deleted once it was read (ADR 0063).
  Future<ImportResult> _review(
    UnclearMessage message,
    LocalMoment came, [
    String? text,
    String? wording,
  ]) async {
    final queue = _ref.read(readingQueueProvider);
    // It can't tell whose card it was, say.
    final asks =
        text != null &&
        {ReviewReason.kind, ReviewReason.amount}.contains(message.reason) &&
        await queue.hasModel();
    await _ref
        .read(reviewItemsRepositoryProvider)
        .add(message, came, text: asks ? text : null, wording: wording);
    if (asks) unawaited(queue.run());
    return ImportResult.review;
  }

  /// Its id.
  Future<String> _savePending(
    MessageDraft draft,
    LocalMoment came,
    Translate tr,
  ) async {
    final MessageDraft(:kind, :amount, :accountId, :day) = draft;
    final entries = _ref.read(entriesRepositoryProvider);
    final time = day == came.day ? came.time : null;
    final categories = await _ref.readOnce(categoriesProvider.future);
    final category = categoryById(categories, draft.categoryId)!;
    String titled(EntryType type) => draft.title.isNotEmpty
        ? draft.title
        : defaultTitle(
            type: type,
            categoryLabel: type == EntryType.expense
                ? categoryLabelWith(tr, category)
                : null,
            tr: tr,
          );
    const pending = EntryStatus.pending;
    Future<String> transfer({String? from, String? to}) => entries.logTransfer(
      title: tr(
        kind == MessageKind.withdrawal
            ? 'messageKind.withdrawal'
            : 'kind.transfer',
      ),
      fromAccountId: from,
      toAccountId: to,
      amount: amount,
      paidDate: day,
      localTime: time,
      status: pending,
    );
    return switch (kind) {
      MessageKind.expense => entries.logPendingExpense(
        title: titled(EntryType.expense),
        accountId: accountId,
        amount: amount,
        categoryId: category.id,
        paidDate: day,
        localTime: time,
      ),
      MessageKind.income => entries.logIncome(
        title: titled(EntryType.income),
        accountId: accountId,
        amount: amount,
        paidDate: day,
        localTime: time,
        status: pending,
      ),
      MessageKind.refund => entries.logRefund(
        title: titled(EntryType.refund),
        accountId: accountId,
        amount: amount,
        categoryId: category.id,
        paidDate: day,
        localTime: time,
        status: pending,
      ),
      MessageKind.withdrawal => transfer(
        from: accountId,
        to: await _ref
            .read(accountsRepositoryProvider)
            .cashFor(amount.currency),
      ),
      MessageKind.transferIn => transfer(to: accountId),
      MessageKind.transferOut => transfer(from: accountId),
      // The rules never draft one: they can't know which Account paid.
      MessageKind.cardPayment => transfer(to: accountId),
    };
  }
}

final textImporterProvider = Provider(TextImporter.new);
