import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_day.dart';
import '../../core/widgets/widgets.dart';
import '../../data/providers.dart';
import '../../domain/calendar_day.dart';
import '../../domain/entry.dart';
import '../../domain/entry_item.dart';
import '../../domain/ledger.dart';
import 'category_display.dart';
import 'entries_providers.dart';

/// What a row is called: a Category's name for an Expense or Refund (a
/// Refund says so first), the kind of Entry otherwise, then its Tags.
String entryTitle(BuildContext context, EntryItem e, WidgetRef ref) {
  final categories = ref.watch(categoriesProvider).value ?? [];
  final tags = ref.watch(tagsProvider).value ?? [];
  final category = categories.where((c) => c.id == e.categoryId).firstOrNull;
  final kind = context.tr('kind.${e.type.name}');
  final base = switch (e.type) {
    EntryType.expense =>
      category == null ? kind : categoryLabel(context, category),
    EntryType.refund =>
      category == null ? kind : '$kind · ${categoryLabel(context, category)}',
    _ => kind,
  };
  final names = [
    for (final t in tags)
      if (e.tagIds.contains(t.id)) t.name,
  ];
  return names.isEmpty ? base : '$base · ${names.join(', ')}';
}

/// Entries grouped by day, newest first: a [DayGroupHeader] with what was
/// spent that day, then a row for each Entry. [action] adds a widget under a
/// row (Restore).
class SliverEntriesFeed extends ConsumerWidget {
  const SliverEntriesFeed({
    super.key,
    required this.items,
    this.onTap,
    this.action,
  });

  final List<EntryItem> items;
  final ValueChanged<EntryItem>? onTap;
  final Widget Function(EntryItem)? action;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final home = ref.watch(settingsProvider).value?.defaultCurrency;
    final categories = ref.watch(categoriesProvider).value ?? [];
    final today = CalendarDay.of(ref.watch(clockProvider)());
    final locale = Localizations.localeOf(context).toLanguageTag();
    final byDay = <CalendarDay, List<EntryItem>>{};
    for (final e in items) {
      (byDay[e.paidDate] ??= []).add(e);
    }
    // Items are newest first already; a day's rows keep that order.
    final rows = <Object>[
      for (final MapEntry(:key, :value) in byDay.entries) ...[key, ...value],
    ];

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

    return SliverList.builder(
      itemCount: rows.length,
      itemBuilder: (context, i) {
        final row = rows[i];
        if (row is CalendarDay) {
          final currency = home ?? 'EGP';
          final total = CashFlow.of([
            for (final e in byDay[row]!) e.flowIn(currency),
          ], currency).moneyOut;
          return DayGroupHeader(label: label(row), total: total);
        }
        final e = row as EntryItem;
        final shown = e.shownIn(home ?? e.amount.currency);
        final category = categories
            .where((c) => c.id == e.categoryId)
            .firstOrNull;
        return Column(
          children: [
            InkWell(
              onTap: onTap == null ? null : () => onTap!(e),
              child: EntryRow(
                category: category?.builtIn,
                title: entryTitle(context, e, ref),
                amount: shown.amount,
                original: shown.original,
                income: e.raisesBalance,
              ),
            ),
            if (action != null) action!(e),
          ],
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
