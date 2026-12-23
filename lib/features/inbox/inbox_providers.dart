import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/accounts_repository.dart';
import '../../data/providers.dart';
import '../../domain/calendar_day.dart';
import '../../domain/default_title.dart';
import '../../domain/entry.dart';
import '../../domain/entry_item.dart';
import '../../domain/import_link.dart';
import '../entries/category_display.dart';
import '../entries/entries_providers.dart';
import '../quick_entry/quick_entry.dart';

/// The Inbox: Pending Entries, live (ADR 0022), whose Paid Date has come.
/// A Pending one an edit moved ahead of today waits until its day
/// (ADR 0023); the app refreshes this when it comes back to the foreground.
final pendingEntriesProvider = StreamProvider<List<EntryItem>>(
  (ref) => _dueNow(ref),
);

/// How many Entries are in the Inbox: its badge and Home's banner.
final pendingCountProvider = StreamProvider<int>(
  (ref) => _dueNow(ref).map((items) => items.length),
);

/// How many of them are Paybacks: Home's banner says those on their own.
final pendingPaybacksProvider = Provider<int>(
  (ref) =>
      (ref.watch(pendingEntriesProvider).value ?? const [])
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

/// What came of an import. Only [added] changes anything.
enum ImportResult { added, unreadable, notReady, failed }

/// Turns text from outside into a Pending Expense, however it arrived: shared,
/// opened as a `qirsh://import` link, or pasted (ADR 0022). It runs the same
/// parser as quick entry. It never confirms, never throws, and saves nothing
/// for text it can't read clearly.
class TextImporter {
  TextImporter(this._ref);

  final Ref _ref;

  /// [tr] names a default Title in the user's language.
  Future<ImportResult> importLink(Uri link, Translate tr) {
    final text = importTextFromLink(link);
    return text == null
        ? Future.value(ImportResult.unreadable)
        : importText(text, tr);
  }

  Future<ImportResult> importText(String raw, Translate tr) async {
    final text = cleanImportText(raw);
    if (text == null) return ImportResult.unreadable;
    try {
      final known = await _ref.read(quickEntryContextProvider.future);
      if (known == null) return ImportResult.notReady;
      final today = CalendarDay.of(_ref.read(clockProvider)());
      final parsed = _ref
          .read(quickEntryParserProvider)
          .parse(text, known.copyWith(today: today));
      if (parsed == null) return ImportResult.unreadable;
      // The typed words name it; with none, its Category does (ADR 0027).
      var title = parsed.title;
      if (title.isEmpty) {
        final categories = await _ref.read(categoriesProvider.future);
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
                (await _ref
                        .read(accountsRepositoryProvider)
                        .defaultCashWallet(parsed.amount.currency))
                    ?.id ??
                AccountsRepository.cashWalletId(parsed.amount.currency),
            amount: parsed.amount,
            categoryId: parsed.categoryId,
            paidDate: parsed.paidDate,
          );
      return ImportResult.added;
    } on Object catch (error) {
      debugPrint('Import failed: $error');
      return ImportResult.failed;
    }
  }
}

final textImporterProvider = Provider(TextImporter.new);
