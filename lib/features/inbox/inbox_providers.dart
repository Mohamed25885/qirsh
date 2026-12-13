import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/accounts_repository.dart';
import '../../data/providers.dart';
import '../../domain/calendar_day.dart';
import '../../domain/entry_item.dart';
import '../../domain/import_link.dart';
import '../../domain/quick_entry_parser.dart';
import '../entries/entries_providers.dart';
import '../quick_entry/quick_entry.dart';

/// The Inbox: Pending Entries, live (ADR 0022).
final pendingEntriesProvider = StreamProvider<List<EntryItem>>(
  (ref) => ref.watch(entriesRepositoryProvider).watchPending(),
);

/// How many Entries are Pending: the Inbox badge.
final pendingCountProvider = StreamProvider<int>(
  (ref) => ref
      .watch(entriesRepositoryProvider)
      .watchPending()
      .map((items) => items.length),
);

/// What came of an import. Only [added] changes anything.
enum ImportResult { added, unreadable, notReady, failed }

/// Turns text from outside into a Pending Expense, however it arrived: shared,
/// opened as a `qirsh://import` link, or pasted (ADR 0022). It runs the same
/// parser as quick entry. It never confirms, never throws, and saves nothing
/// for text it can't read clearly.
class TextImporter {
  TextImporter(this._ref);

  final Ref _ref;

  Future<ImportResult> importLink(Uri link) {
    final text = importTextFromLink(link);
    return text == null
        ? Future.value(ImportResult.unreadable)
        : importText(text);
  }

  Future<ImportResult> importText(String raw) async {
    final text = cleanImportText(raw);
    if (text == null) return ImportResult.unreadable;
    try {
      final known = await _ref.read(quickEntryContextProvider.future);
      if (known == null) return ImportResult.notReady;
      final today = CalendarDay.of(_ref.read(clockProvider)());
      final ParsedExpense? parsed;
      try {
        parsed = _ref
            .read(quickEntryParserProvider)
            .parse(text, known.copyWith(today: today));
      } on AccountCurrencyMismatch {
        return ImportResult.unreadable;
      }
      if (parsed == null) return ImportResult.unreadable;
      // The typed words name it; with none, its Category does (ADR 0026).
      var title = parsed.title;
      if (title.isEmpty) {
        final categories = await _ref.read(categoriesProvider.future);
        final category = categories.where((c) => c.id == parsed!.categoryId);
        title = category.isEmpty
            ? 'kind.expense'.tr()
            : category.first.builtIn != null
            ? 'categoryName.${category.first.builtIn}'.tr()
            : category.first.name ?? 'kind.expense'.tr();
      }
      await _ref
          .read(entriesRepositoryProvider)
          .logPendingExpense(
            title: title,
            accountId:
                parsed.accountId ??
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
