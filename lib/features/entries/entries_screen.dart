import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_day.dart';
import '../../core/motion/page_route.dart';
import '../../core/widgets/money_text.dart';
import '../../core/widgets/month_switcher.dart';
import '../../core/widgets/picker_sheet.dart';
import '../../core/widgets/segmented_control.dart';
import '../../core/widgets/widgets.dart';
import '../../data/providers.dart';
import '../../domain/calendar_day.dart';
import '../../domain/entry.dart';
import '../../domain/entry_item.dart';
import '../../domain/money.dart';
import '../accounts/account_display.dart';
import '../budgets/budgets_providers.dart';
import 'category_display.dart';
import 'edit_entry_screen.dart';
import '../trips/trips_providers.dart';
import 'entries_feed.dart';
import 'entries_months.dart';
import 'entries_providers.dart';
import 'entry_actions.dart';
import 'entry_undo.dart';
import 'recently_deleted_screen.dart';

/// The Entries tab: In, Out and Net, the view switch, search and filters, then
/// the Entries by day, a Calendar over a month's, or a row for each month
/// (docs/design/theme.md).
class EntriesScreen extends ConsumerStatefulWidget {
  const EntriesScreen({super.key});

  @override
  ConsumerState<EntriesScreen> createState() => _EntriesScreenState();
}

class _EntriesScreenState extends ConsumerState<EntriesScreen> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(entryItemsProvider).value ?? [];
    final query = ref.watch(entriesQueryProvider);
    // Empty until onboarding is done, as on Home.
    final home = ref.watch(settingsProvider).value?.defaultCurrency;
    if (home == null) return Scaffold(appBar: AppBar());
    final categories = ref.watch(categoriesProvider).value ?? [];
    final tags = ref.watch(tagsProvider).value ?? [];
    final trips = ref.watch(tripsProvider).value ?? [];
    final accounts = ref.watch(allBalancesProvider).value ?? [];
    final text = query.text.trim().toLowerCase();

    // The search matches the Title and Description, and also the Category,
    // Tags and Accounts, which a row no longer spells out.
    bool matches(EntryItem e) {
      if (!query.filter.matches(e)) return false;
      if (text.isEmpty) return true;
      final haystack = [
        e.title,
        e.description ?? '',
        if (categoryById(categories, e.categoryId) case final c?)
          categoryLabel(context, c),
        for (final t in tags)
          if (e.tagIds.contains(t.id)) t.name,
        for (final l in e.legs)
          for (final b in accounts)
            if (b.account.id == l.accountId) accountName(context, b.account),
      ].join(' ').toLowerCase();
      return haystack.contains(text);
    }

    final matching = [
      for (final e in all)
        if (matches(e)) e,
    ];
    final view = query.view;
    final today = ref.watch(currentMonthDayProvider);
    final month = query.day?.firstOfMonth ?? query.month ?? today.firstOfMonth;
    final calendar = view == EntriesView.calendar;
    // The Calendar's figures are its month's; the list under it narrows to
    // the picked day.
    final shown = calendar
        ? [
            for (final e in matching)
              if (e.paidDate.firstOfMonth == month) e,
          ]
        : matching;
    final listed = calendar && query.day != null
        ? [
            for (final e in shown)
              if (e.paidDate == query.day) e,
          ]
        : shown;
    // Newest first, so the ends of the list are the ends of time.
    final oldest = all.isEmpty ? today : all.last.paidDate;
    final newest = all.isEmpty ? today : all.first.paidDate;
    final locale = Localizations.localeOf(context).toLanguageTag();
    String monthName(CalendarDay m) =>
        formatMonth(m, locale, now: today, arabicIndicDigits: ref.arabicIndic);
    final flow = summaryOf(shown, home);
    final net = Money(flow.moneyIn.minorUnits - flow.moneyOut.minorUnits, home);
    final notifier = ref.read(entriesQueryProvider.notifier);
    final filter = query.filter;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('nav.entries')),
        actions: [
          IconButton(
            tooltip: context.tr('recentlyDeleted'),
            icon: const Icon(Icons.history),
            onPressed: () => Navigator.of(context).push(
              MotionPageRoute<void>(
                builder: (_) => const RecentlyDeletedScreen(),
              ),
            ),
          ),
        ],
      ),
      body: CustomScrollView(
        controller: _scroll,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
            sliver: SliverList.list(
              children: [
                // In · Out · Net, inset and spaced, not edge to edge.
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
                  child: Row(
                    spacing: 16,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Figure(
                        context.tr('summaryIn'),
                        flow.moneyIn,
                        income: flow.moneyIn.minorUnits > 0,
                      ),
                      _Figure(context.tr('summaryOut'), flow.moneyOut),
                      _Figure(context.tr('summaryNet'), net),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedControl<EntriesView>(
                    options: [
                      for (final v in EntriesView.values)
                        SegmentedOption(v, context.tr('entriesView.${v.name}')),
                    ],
                    selected: view,
                    onChanged: notifier.setView,
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('search'),
                  // Kept, as the text itself is, while moving between tabs.
                  initialValue: query.text,
                  onChanged: notifier.setText,
                  decoration: InputDecoration(
                    hintText: context.tr('searchEntries'),
                    prefixIcon: const Icon(Icons.search),
                  ),
                ),
                const SizedBox(height: 8),
                ChipRow(
                  children: [
                    _FilterChip<EntryType>(
                      id: 'type',
                      title: context.tr('entryType'),
                      all: context.tr('allTypes'),
                      value: filter.type,
                      options: [
                        for (final t in EntryType.values)
                          (t, context.tr('kind.${t.name}')),
                      ],
                      onChanged: (v) =>
                          notifier.setFilter(filter.copyWith(type: () => v)),
                    ),
                    _FilterChip<String>(
                      id: 'account',
                      title: context.tr('account'),
                      all: context.tr('allAccounts'),
                      value: filter.accountId,
                      options: [
                        for (final b in accounts)
                          (b.account.id, accountName(context, b.account)),
                      ],
                      onChanged: (v) => notifier.setFilter(
                        filter.copyWith(accountId: () => v),
                      ),
                    ),
                    _FilterChip<String>(
                      id: 'category',
                      title: context.tr('category'),
                      all: context.tr('allCategories'),
                      value: filter.categoryId,
                      options: [
                        for (final c in categories)
                          (c.id, categoryLabel(context, c)),
                      ],
                      leading: (id) {
                        final c = categoryById(categories, id);
                        return c == null
                            ? null
                            : Icon(c.look.icon, color: c.look.colour);
                      },
                      onChanged: (v) => notifier.setFilter(
                        filter.copyWith(categoryId: () => v),
                      ),
                    ),
                    _FilterChip<String>(
                      id: 'tag',
                      title: context.tr('tag'),
                      all: context.tr('allTags'),
                      value: filter.tagId,
                      options: [for (final t in tags) (t.id, t.name)],
                      leading: (id) {
                        final t = tags.where((t) => t.id == id).firstOrNull;
                        return t == null
                            ? null
                            : Icon(
                                Icons.circle,
                                size: 12,
                                color: t.colourValue,
                              );
                      },
                      onChanged: (v) =>
                          notifier.setFilter(filter.copyWith(tagId: () => v)),
                    ),
                    if (trips.isNotEmpty)
                      _FilterChip<String>(
                        id: 'trip',
                        title: context.tr('trip'),
                        all: context.tr('allTrips'),
                        value: filter.tripId,
                        options: [
                          for (final t in trips.reversed) (t.id, t.name),
                        ],
                        onChanged: (v) => notifier.setFilter(
                          filter.copyWith(tripId: () => v),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (calendar)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              sliver: SliverList.list(
                children: [
                  MonthSwitcher(
                    id: 'entriesMonth',
                    month: month,
                    label: monthName(month),
                    first: (oldest < today ? oldest : today).firstOfMonth,
                    last: (newest > today ? newest : today).firstOfMonth,
                    onChanged: notifier.openMonth,
                  ),
                  EntriesCalendar(
                    month: month,
                    today: today,
                    picked: query.day,
                    items: shown,
                    currency: home,
                    onPick: notifier.toggleDay,
                  ),
                  if (flow.uncounted > 0) _uncounted(context, flow.uncounted),
                ],
              ),
            ),
          if (view == EntriesView.monthly)
            SliverList.list(
              children: [
                const SizedBox(height: 8),
                if (flow.uncounted > 0) _uncounted(context, flow.uncounted),
                for (final MapEntry(:key, :value) in byMonth(shown).entries)
                  EntriesMonthRow(
                    key: Key('month.$key'),
                    label: monthName(key),
                    flow: summaryOf(value, home),
                    onTap: () {
                      notifier.openMonth(key);
                      // The list may have been far down its months.
                      _scroll.jumpTo(0);
                    },
                  ),
              ],
            )
          else
            SliverEntriesFeed(
              items: listed,
              onSwipeDelete: (e) => deleteEntryWithUndo(context, ref, e.id),
              onLongPress: (e) => showEntryActions(context, ref, e),
              onTap: (e) => Navigator.of(context).push(
                MotionPageRoute<void>(
                  builder: (_) => EditEntryScreen(entry: e),
                ),
              ),
            ),
          if (listed.isEmpty)
            SliverToBoxAdapter(
              child: emptyNote(
                context,
                all.isEmpty
                    ? 'noEntries'
                    : matching.isEmpty
                    ? 'noMatches'
                    : 'noEntriesHere',
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }

  /// Entries with no rate are left out of the totals, which says so.
  Widget _uncounted(BuildContext context, int count) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
    child: Text(
      context.tr('entriesNotCounted', args: [ref.digits('$count')]),
      style: Theme.of(context).textTheme.bodySmall!
          .copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
    ),
  );
}

/// One of In, Out or Net: a small caption over a semi-bold amount.
class _Figure extends StatelessWidget {
  const _Figure(this.label, this.money, {this.income = false});

  final String label;
  final Money money;
  final bool income;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final caption = theme.textTheme.labelMedium!.copyWith(
      fontSize: 13,
      color: theme.colorScheme.onSurfaceVariant,
    );
    final below = money.minorUnits < 0;
    return Expanded(
      child: Column(
        children: [
          Text(label, style: caption),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: MoneyText(
              below ? -money : money,
              income: income,
              style: theme.textTheme.titleSmall!.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          // On its own line, or the amount would shrink to make room for it.
          if (below)
            Text(
              context.tr('belowZero'),
              textAlign: TextAlign.center,
              style: caption,
            ),
        ],
      ),
    );
  }
}

/// A chip that shows what one filter is set to, and opens a list of its
/// options, with "All" first.
class _FilterChip<T> extends StatelessWidget {
  const _FilterChip({
    required this.id,
    required this.title,
    required this.all,
    required this.value,
    required this.options,
    required this.onChanged,
    this.leading,
  });

  final String id;

  /// The sheet's title.
  final String title;
  final String all;
  final T? value;
  final List<(T, String)> options;

  /// A small mark before an option's name (a Category's icon, a Tag's dot).
  final Widget? Function(T)? leading;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    final current = options.where((o) => o.$1 == value).firstOrNull;
    // Spaced by the ChipRow it sits in.
    return FilterChip(
      key: Key('filter.$id'),
      label: Text(current?.$2 ?? all),
      selected: current != null,
      showCheckmark: false,
      onSelected: (_) async {
        // The record tells "All" (null) from a sheet closed without a pick.
        final picked = await showPickerSheet<T?>(
          context,
          title: title,
          selected: value,
          options: [
            (value: null, label: all, leading: null),
            for (final (v, label) in options)
              (value: v, label: label, leading: leading?.call(v)),
          ],
        );
        if (picked != null) onChanged(picked.value);
      },
    );
  }
}
