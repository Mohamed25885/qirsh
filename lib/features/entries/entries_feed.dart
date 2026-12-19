import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_day.dart';
import '../../core/motion/entry_row_motion.dart';
import '../../core/motion/motion.dart';
import '../../core/widgets/delete_button.dart';
import '../../core/widgets/widgets.dart';
import '../../data/database.dart';
import '../../data/providers.dart';
import '../../domain/calendar_day.dart';
import '../../domain/entry_item.dart';
import '../../domain/ledger.dart';
import '../accounts/accounts_providers.dart';
import 'category_display.dart';
import 'debit_card_chips.dart';
import 'entries_providers.dart';

/// Entries grouped by day, newest first: a [DayGroupHeader] with what was
/// spent that day, then a row for each Entry. [action] adds a widget under a
/// row (Restore).
///
/// A new Entry's row drops in and glows; a deleted one slides toward the end
/// and its space closes (docs/design/theme.md, "Motion"). Both are off under
/// Reduce motion.
class SliverEntriesFeed extends ConsumerStatefulWidget {
  const SliverEntriesFeed({
    super.key,
    required this.items,
    this.onTap,
    this.onLongPress,
    this.action,
    this.onSwipeDelete,
  });

  final List<EntryItem> items;
  final ValueChanged<EntryItem>? onTap;

  /// A long-press on a row (the Entries tab opens its ActionSheet).
  final ValueChanged<EntryItem>? onLongPress;
  final Widget Function(EntryItem)? action;

  /// Swiping a row toward the start deletes its Entry (the caller offers
  /// Undo). Null: rows don't swipe.
  final Future<void> Function(EntryItem)? onSwipeDelete;

  @override
  ConsumerState<SliverEntriesFeed> createState() => _SliverEntriesFeedState();
}

class _SliverEntriesFeedState extends ConsumerState<SliverEntriesFeed> {
  /// The rows (days and Entries) of the last build, to find what has gone.
  List<Object> _before = const [];

  /// Rows sliding out, by Entry id, with the place they held.
  final _leaving = <String, ({EntryItem item, int at})>{};

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    final home = ref.watch(settingsProvider).value?.defaultCurrency;
    if (home == null) return const SliverToBoxAdapter();
    final categories = ref.watch(categoriesProvider).value ?? [];
    final tags = ref.watch(tagsProvider).value ?? [];
    // A card since deleted isn't here, so its Entries show no card.
    final cards = {
      for (final d in ref.watch(debitCardsProvider).value ?? <DebitCard>[])
        d.id: d.last4,
    };
    final changes = ref.watch(entryChangesProvider);
    final clock = ref.watch(clockProvider);
    final now = clock();
    final today = CalendarDay.of(now);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final byDay = <CalendarDay, List<EntryItem>>{};
    for (final e in items) {
      (byDay[e.paidDate] ??= []).add(e);
    }
    // Items are newest first already; a day's rows keep that order.
    final rows = <Object>[
      for (final MapEntry(:key, :value) in byDay.entries) ...[key, ...value],
    ];

    // An Entry that was deleted (not just filtered out) slides away from the
    // place it held.
    final ids = {for (final e in items) e.id};
    if (!Motion.off(context)) {
      for (final (i, e) in _before.indexed) {
        if (e is EntryItem &&
            !ids.contains(e.id) &&
            EntryChanges.recent(changes.removed, e.id, now)) {
          _leaving.putIfAbsent(e.id, () => (item: e, at: i));
        }
      }
    } else {
      _leaving.clear();
    }
    _before = [...rows];
    for (final l in _leaving.values.toList()..sort((a, b) => a.at - b.at)) {
      if (ids.contains(l.item.id)) {
        _leaving.remove(l.item.id);
        continue;
      }
      rows.insert(l.at.clamp(0, rows.length), l);
    }

    String label(CalendarDay day) {
      if (day == today) return context.tr('today');
      if (day ==
          CalendarDay.of(DateTime(today.year, today.month, today.day - 1))) {
        return context.tr('yesterday');
      }
      return formatDay(
        DateTime(day.year, day.month, day.day),
        locale,
        arabicIndicDigits: ref.arabicIndic,
      );
    }

    Widget rowOf(EntryItem e) {
      final shown = e.shownIn(home);
      final category = categoryById(categories, e.categoryId);
      final swipe = widget.onSwipeDelete;
      Widget row = InkWell(
        onTap: widget.onTap == null ? null : () => widget.onTap!(e),
        onLongPress: widget.onLongPress == null
            ? null
            : () => widget.onLongPress!(e),
        child: EntryRow(
          category: category?.builtIn,
          style: category?.look,
          title: e.title,
          subtitle: entrySubtitle(
            context,
            e,
            categories,
            tags,
            card: switch (cards[e.debitCardId]) {
              final last4? => cardTag(last4, arabicIndic: ref.arabicIndic),
              null => null,
            },
          ),
          amount: shown.amount,
          original: shown.original,
          income: e.raisesBalance,
        ),
      );
      if (swipe != null) {
        row = SwipeToDelete(
          dismissKey: e.id,
          onDelete: () => swipe(e),
          child: row,
        );
      }
      return Column(
        children: [row, if (widget.action != null) widget.action!(e)],
      );
    }

    return SliverList.builder(
      itemCount: rows.length,
      itemBuilder: (context, i) {
        final row = rows[i];
        if (row is CalendarDay) {
          final total = CashFlow.of([
            for (final e in byDay[row]!) e.flowIn(home),
          ], home).moneyOut;
          return DayGroupHeader(label: label(row), total: total);
        }
        if (row is ({EntryItem item, int at})) {
          return LeavingRow(
            key: ValueKey('leaving:${row.item.id}'),
            onGone: () {
              if (mounted) setState(() => _leaving.remove(row.item.id));
            },
            child: rowOf(row.item),
          );
        }
        final e = row as EntryItem;
        return NewEntryRow(
          key: ValueKey('entry:${e.id}'),
          id: e.id,
          isNew: EntryChanges.recent(changes.added, e.id, now),
          child: rowOf(e),
        );
      },
    );
  }
}

/// Used for the empty state of both lists.
Widget emptyNote(BuildContext context, String key) => Padding(
  padding: const EdgeInsets.all(32),
  child: Center(
    child: Text(
      context.tr(key),
      textAlign: TextAlign.center,
      style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
    ),
  ),
);

/// The money in, out and net of [items], for the summary row.
CashFlow summaryOf(List<EntryItem> items, String currency) =>
    CashFlow.of([for (final e in items) e.flowIn(currency)], currency);
