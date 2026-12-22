import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/motion/page_route.dart';
import '../../core/widgets/money_text.dart';
import '../../core/widgets/picker_sheet.dart';
import '../../core/widgets/segmented_control.dart';
import '../../core/widgets/widgets.dart';
import '../../data/providers.dart';
import '../../domain/entry.dart';
import '../../domain/entry_item.dart';
import '../../domain/money.dart';
import '../accounts/account_display.dart';
import 'category_display.dart';
import 'edit_entry_screen.dart';
import '../trips/trips_providers.dart';
import 'entries_feed.dart';
import 'entries_providers.dart';
import 'entry_actions.dart';
import 'entry_undo.dart';
import 'recently_deleted_screen.dart';

/// The Entries tab: In, Out and Net, the view switch, search and filters, and
/// the Entries grouped by day (docs/design/theme.md).
class EntriesScreen extends ConsumerWidget {
  const EntriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(entryItemsProvider).value ?? [];
    final query = ref.watch(entriesQueryProvider);
    // Empty until onboarding is done, as on Home.
    final home = ref.watch(settingsProvider).value?.defaultCurrency;
    if (home == null) return Scaffold(appBar: AppBar());
    final categories = ref.watch(categoriesProvider).value ?? [];
    final tags = ref.watch(tagsProvider).value ?? [];
    final trips = ref.watch(tripsProvider).value ?? [];
    final accounts = ref.watch(balancesProvider).value ?? [];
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

    final shown = [
      for (final e in all)
        if (matches(e)) e,
    ];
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
                // Calendar and Monthly come with Reports.
                // shortcut: only Daily is built, upgrade when Reports lands.
                SizedBox(
                  width: double.infinity,
                  child: SegmentedControl<_EntriesView>(
                    options: [
                      SegmentedOption(
                        _EntriesView.daily,
                        context.tr('entriesView.daily'),
                      ),
                      SegmentedOption(
                        _EntriesView.calendar,
                        context.tr('entriesView.calendar'),
                        enabled: false,
                      ),
                      SegmentedOption(
                        _EntriesView.monthly,
                        context.tr('entriesView.monthly'),
                        enabled: false,
                      ),
                    ],
                    selected: _EntriesView.daily,
                    onChanged: (_) {},
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('search'),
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
          SliverEntriesFeed(
            items: shown,
            onSwipeDelete: (e) => deleteEntryWithUndo(context, ref, e.id),
            onLongPress: (e) => showEntryActions(context, ref, e),
            onTap: (e) => Navigator.of(context).push(
              MotionPageRoute<void>(builder: (_) => EditEntryScreen(entry: e)),
            ),
          ),
          if (shown.isEmpty)
            SliverToBoxAdapter(
              child: emptyNote(
                context,
                all.isEmpty ? 'noEntries' : 'noMatches',
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }
}

/// The Entries tab's views. Only [daily] is built.
enum _EntriesView { daily, calendar, monthly }

/// One of In, Out or Net: a small caption over a semi-bold amount.
class _Figure extends StatelessWidget {
  const _Figure(this.label, this.money, {this.income = false});

  final String label;
  final Money money;
  final bool income;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: theme.textTheme.labelMedium!.copyWith(
              fontSize: 13,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: MoneyText(
              money,
              income: income,
              style: theme.textTheme.titleSmall!.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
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
