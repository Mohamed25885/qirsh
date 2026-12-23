import 'dart:math';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_money.dart';
import '../../core/motion/entry_row_motion.dart';
import '../../core/motion/page_route.dart';
import '../../core/number_marks.dart';
import '../../core/theme.dart';
import '../../core/widgets/daily_budget_ring.dart';
import '../../core/widgets/day_bars.dart';
import '../../core/widgets/delete_button.dart';
import '../../core/widgets/money_text.dart';
import '../../core/widgets/picker_sheet.dart';
import '../../core/widgets/projected_bar.dart';
import '../../core/widgets/widgets.dart';
import '../../data/accounts_repository.dart';
import '../../data/providers.dart';
import '../../domain/account.dart';
import '../../domain/coverage.dart';
import '../../domain/entry_item.dart';
import '../../domain/money.dart';
import '../../domain/trip.dart';
import '../../domain/trip_budget.dart';
import '../accounts/account_display.dart';
import '../budgets/budgets_providers.dart';
import '../entries/category_display.dart';
import '../entries/edit_entry_screen.dart';
import '../entries/entries_providers.dart';
import '../entries/entry_actions.dart';
import '../entries/entry_undo.dart';
import '../entries/suggested_currency.dart';
import '../home/add_menu.dart';
import '../quick_entry/quick_entry.dart';
import '../reading/scan_sheet.dart';
import 'trip_mode.dart';
import 'end_trip_screen.dart';
import 'trip_screen.dart';
import 'trip_text.dart';
import 'trips_providers.dart';

/// Trip Mode: in place of Home while [trip] is on. Where the Trip stands
/// against its Daily Budget, today's Entries of the Trip, and quick entry
/// (canvas Trip). Nothing of home life shows here.
class TripModeScreen extends ConsumerWidget {
  const TripModeScreen({super.key, required this.trip});

  final Trip trip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Kept loaded, so a line typed in the bar is read at once.
    ref.watch(quickEntryContextProvider);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final own = trip.currency;
    final home = ref.watch(settingsProvider).value?.defaultCurrency;
    final today = ref.watch(currentMonthDayProvider);
    final totals = ref
        .watch(tripTotalsProvider((tripId: trip.id, currency: own)))
        .value;
    final budget = totals == null ? null : TripBudget(trip, totals, today);
    final entries = [
      for (final e in ref.watch(entryItemsProvider).value ?? <EntryItem>[])
        if (e.tripId == trip.id) e,
    ];
    final balances = ref.watch(balancesProvider).value ?? [];
    final wallet = ref.watch(homeWalletProvider);
    final cash = tripCash(trip, entries, balances);
    final day = trip.start.daysUntil(today) + 1;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          key: const Key('homeMode'),
          tooltip: context.tr('homeMode'),
          icon: const Icon(Icons.home_outlined),
          onPressed: () => showHomeMode(ref, trip),
        ),
        titleSpacing: 0,
        title: Row(
          children: [
            Icon(Icons.flight_takeoff, size: 20, color: scheme.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    trip.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleLarge!.copyWith(
                      fontSize: 20,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    tripDayText(context, ref, trip, day),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _muted(theme, 13),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          PopupMenuButton<VoidCallback>(
            key: const Key('tripMenu'),
            tooltip: context.tr('tripMenu'),
            onSelected: (action) => action(),
            itemBuilder: (_) => [
              PopupMenuItem(
                key: const Key('tripOverview'),
                value: () => Navigator.of(context).push(
                  MotionPageRoute<void>(
                    builder: (_) => TripScreen(tripId: trip.id),
                  ),
                ),
                child: Text(context.tr('tripOverview')),
              ),
              PopupMenuItem(
                key: const Key('pauseTrip'),
                value: () => pauseTripMode(ref, trip),
                child: Text(context.tr('pauseTripMode')),
              ),
              PopupMenuItem(
                key: const Key('endTripNow'),
                value: () => openEndTrip(context, trip),
                child: Text(context.tr('endTripNow')),
              ),
            ],
          ),
        ],
      ),
      body: BottomFade(
        child: ListView(
          padding: const EdgeInsets.only(bottom: kBottomFade + 16),
          children: [
            if (cash.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ChipRow(
                  inset: 16,
                  children: [
                    for (final b in cash)
                      AccountChip(
                        key: Key('tripCash.${b.account.id}'),
                        icon: accountIcon(b.account.type),
                        name: accountName(context, b.account),
                        balance: b.balance,
                        warn: b.account.type.warnsBelowZero(b.balance),
                      ),
                  ],
                ),
              ),
            if (budget != null) ...[
              _Standing(budget),
              _Days(budget, entries: entries),
              _Today(budget, entries: entries),
              _Pool(budget, home: home),
            ],
          ],
        ),
      ),
      bottomNavigationBar: wallet == null
          ? null
          : SafeArea(
              top: false,
              child: QuickEntryBar(
                currency:
                    ref.watch(suggestedCurrencyProvider).value?.currency ??
                    home,
                hint: context.tr('quickEntryTripHint'),
                onSubmit: (text) => runQuickEntry(context, ref, text),
                onAdd: () => showAddMenuSheet(context, account: wallet.account),
                onScan: () => showScanSheet(context, ref),
              ),
            ),
    );
  }
}

TextStyle _muted(ThemeData theme, double size) => theme.textTheme.bodySmall!
    .copyWith(fontSize: size, color: theme.colorScheme.onSurfaceVariant);

/// Money inside a sentence: whole amounts drop their cents.
String _line(BuildContext context, WidgetRef ref, Money m) => moneyShortLine(
  m,
  Localizations.localeOf(context).toLanguageTag(),
  arabicIndic: ref.arabicIndic,
  marks: ref.marks,
);

/// [m] without its cents, when it has a whole unit to show. Never rounded up,
/// so keeping to it is always enough.
Money _whole(Money m) {
  final unit = Money.unitOf(m.currency);
  return m.minorUnits < unit
      ? m
      : Money(m.minorUnits ~/ unit * unit, m.currency);
}

/// The Daily Budget ring, and beside it what was saved or a Catch-up.
class _Standing extends ConsumerStatefulWidget {
  const _Standing(this.budget);

  final TripBudget budget;

  @override
  ConsumerState<_Standing> createState() => _StandingState();
}

class _StandingState extends ConsumerState<_Standing> {
  /// The days a Catch-up is over; null for all the days left.
  int? _days;

  /// The days a Catch-up can be picked over, besides the most it may be.
  List<int> get _options {
    final b = widget.budget;
    final fewest = b.minCatchUpDays;
    if (fewest == null) return const [];
    return {
      for (final n in b.trip.end == null
          ? {3, 7}
          : {fewest, 2, 3, 4, 5, 7, 10, 14, 21, 30})
        if (n >= fewest && n < b.daysAfterToday) n,
    }.toList()..sort();
  }

  Future<void> _pickDays() async {
    final all = widget.budget.daysAfterToday;
    final options = _options;
    final picked = await showPickerSheet<int?>(
      context,
      title: context.tr('catchUpOver'),
      selected: options.contains(_days) ? _days : null,
      options: [
        (value: null, label: _daysLeft(all), leading: null),
        for (final n in options)
          (
            value: n,
            label: ref.digits(context.plural('dayCount', n)),
            leading: null,
          ),
      ],
    );
    if (picked != null && mounted) setState(() => _days = picked.value);
  }

  /// With no last day there are no days left to speak of.
  String _daysLeft(int all) => ref.digits(
    context.plural(
      widget.budget.trip.end == null ? 'catchUpDays' : 'catchUpDaysLeft',
      all,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final b = widget.budget;
    String money(Money m) => _line(context, ref, m);
    final spent = Money(max(b.spentToday.minorUnits, 0), b.currency);
    final over = b.leftToday.minorUnits < 0;
    final all = b.daysAfterToday;
    // A pick the Trip has since outgrown falls back to all the days left.
    final days = _days != null && b.catchUp(_days!) != null ? _days! : all;
    final catchUp = b.catchUp(days);
    final ring = DailyBudgetRing(
      key: const Key('dailyRing'),
      spent: b.dailyBudget.minorUnits == 0
          ? (spent.minorUnits > 0 ? 1 : 0)
          : spent.minorUnits / b.dailyBudget.minorUnits,
      left: over ? Money(0, b.currency) : b.leftToday,
      label: over
          ? context.tr('overToday', args: [money(-b.leftToday)])
          : context.tr('leftToday'),
      over: over,
    );
    final amber = theme.textTheme.bodyMedium!.copyWith(
      color: scheme.error,
      fontWeight: FontWeight.w500,
    );
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr(
            'ofDailyBudget',
            args: [money(spent), money(b.dailyBudget)],
          ),
          key: const Key('ofDailyBudget'),
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 8),
        if (b.over.minorUnits == 0)
          Text(
            b.saved.minorUnits == 0
                ? context.tr('tripOnTrack')
                : context.tr('tripSaved', args: [money(b.saved)]),
            key: const Key('tripStanding'),
            style: amber.copyWith(color: goodNewsText(scheme)),
          )
        else ...[
          Text(
            catchUp == null
                ? context.tr('tripOverSoFar', args: [money(b.over)])
                : context.plural(
                    'tripCatchUp',
                    days,
                    args: [ref.digits('$days')],
                    namedArgs: {
                      'over': money(b.over),
                      'daily': money(_whole(catchUp)),
                    },
                  ),
            key: const Key('tripStanding'),
            style: amber,
          ),
          if (catchUp != null && _options.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: ActionChip(
                key: const Key('catchUpDays'),
                label: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        days == all
                            ? _daysLeft(all)
                            : ref.digits(context.plural('catchUpDays', days)),
                      ),
                    ),
                    const Icon(Icons.arrow_drop_down, size: 18),
                  ],
                ),
                onPressed: _pickDays,
              ),
            ),
        ],
        for (final note in [
          if (b.totals.uncounted > 0)
            context.tr(
              'entriesNotCounted',
              args: [ref.digits('${b.totals.uncounted}')],
            ),
          if (b.totals.approximate) context.tr('olderRateNote'),
        ])
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(note, style: _muted(theme, 12)),
          ),
      ],
    );
    // Beside the ring, or under it when the words would have no room.
    final narrow =
        MediaQuery.sizeOf(context).width /
            MediaQuery.textScalerOf(context).scale(1) <
        340;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      child: narrow
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 16,
              children: [
                Center(child: ring),
                words,
              ],
            )
          : Row(
              spacing: 20,
              children: [
                ring,
                Expanded(child: words),
              ],
            ),
    );
  }
}

/// A bar for each day of the Trip, and what the dashed line is.
class _Days extends ConsumerWidget {
  const _Days(this.budget, {required this.entries});

  final TripBudget budget;
  final List<EntryItem> entries;

  /// "Hostel spread over 4 nights", for what today's figure has a share of.
  String? _spread(BuildContext context, WidgetRef ref) {
    final today = budget.trip.start.plusDays(budget.dayNumber - 1);
    final spread = [
      for (final s in budget.totals.spends)
        if (s.part == TripPart.daily && s.amount.minorUnits > 0)
          if (s.coverage case final c?
              when c.count > 1 && c.covered.contains(today))
            (id: s.entryId, coverage: c),
    ];
    if (spread.isEmpty) return null;
    if (spread.length > 1) {
      return ref.digits(context.plural('expensesSpread', spread.length));
    }
    final (:id, :coverage) = spread.single;
    final title = entries.where((e) => e.id == id).firstOrNull?.title;
    return title == null
        ? null
        : context.plural(
            coverage.unit == CoverageUnit.nights
                ? 'spreadNights'
                : 'spreadDays',
            coverage.count,
            // Only the count: the Title stays as it was typed.
            args: [ref.digits('${coverage.count}')],
            namedArgs: {'name': isolate(title)},
          );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final spread = _spread(context, ref);
    final line = _line(context, ref, budget.dailyBudget);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DayBars(
            key: const Key('dayBars'),
            days: [
              for (final d in budget.spentOn) d.minorUnits,
              // A Trip with no last day starts with a week, not one wide bar.
              if (budget.trip.end == null)
                for (var i = budget.spentOn.length; i < 7; i++) 0,
            ],
            budget: budget.dailyBudget.minorUnits,
            today: budget.dayNumber - 1,
            semanticLabel: [
              context.tr('spentEachDay'),
              for (final (i, d)
                  in budget.spentOn.take(budget.dayNumber).indexed)
                ref.digits(
                  context.tr(
                    'dayAmount',
                    args: [
                      '${i + 1}',
                      _line(
                        context,
                        ref,
                        Money(max(d.minorUnits, 0), d.currency),
                      ),
                    ],
                  ),
                ),
            ].join(', '),
          ),
          const SizedBox(height: 6),
          Text(
            [
              '- - ${context.tr('dailyBudgetLine', args: [line])}',
              ?spread,
            ].join(' · '),
            style: _muted(Theme.of(context), 12),
          ),
        ],
      ),
    );
  }
}

/// The Trip's Entries of today, the earliest first, and today's spending.
class _Today extends ConsumerWidget {
  const _Today(this.budget, {required this.entries});

  final TripBudget budget;
  final List<EntryItem> entries;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final muted = _muted(Theme.of(context), 13);
    final today = budget.trip.start.plusDays(budget.dayNumber - 1);
    final rows = [
      for (final e in entries.reversed)
        if (e.paidDate == today) e,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  ref.digits(
                    context.tr('todayDay', args: ['${budget.dayNumber}']),
                  ),
                  style: muted,
                ),
              ),
              const SizedBox(width: 12),
              MoneyText(
                Money(
                  max(budget.spentToday.minorUnits, 0),
                  budget.currency,
                ),
                key: const Key('spentToday'),
                style: muted,
              ),
            ],
          ),
        ),
        if (rows.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
            child: Text(context.tr('noTripEntriesToday'), style: muted),
          ),
        for (final e in rows)
          _TodayRow(
            key: ValueKey('entry:${e.id}'),
            entry: e,
            currency: budget.currency,
          ),
      ],
    );
  }
}

class _TodayRow extends ConsumerWidget {
  const _TodayRow({super.key, required this.entry, required this.currency});

  final EntryItem entry;

  /// The Trip Budget's.
  final String currency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final e = entry;
    final categories = ref.watch(categoriesProvider).value ?? [];
    final category = categoryById(categories, e.categoryId);
    final account = (ref.watch(allBalancesProvider).value ?? <AccountBalance>[])
        .where((b) => b.account.id == e.legs.first.accountId)
        .firstOrNull
        ?.account;
    final value = ref
        .watch(entryValueProvider((entryId: e.id, currency: currency)))
        .value;
    return NewEntryRow(
      id: e.id,
      isNew: EntryChanges.recent(
        ref.watch(entryChangesProvider).added,
        e.id,
        ref.watch(clockProvider)(),
      ),
      child: SwipeToDelete(
        dismissKey: e.id,
        onDelete: () => deleteEntryWithUndo(context, ref, e.id),
        child: InkWell(
          onTap: () => Navigator.of(context).push(
            MotionPageRoute<void>(builder: (_) => EditEntryScreen(entry: e)),
          ),
          onLongPress: () => showEntryActions(context, ref, e),
          child: EntryRow(
            category: category?.builtIn,
            style: category?.look,
            title: e.title,
            subtitle: [
              if (e.localTime case final time?) isolate(ref.digits(time.clock)),
              if (account != null) accountWithCard(context, ref, account),
              if (e.oneOff) context.tr('oneOff'),
            ].join(' · '),
            amount: value ?? e.paid,
            original: value == null ? null : e.paid,
            income: e.raisesBalance,
          ),
        ),
      ),
    );
  }
}

/// The Daily Pool, when there is a Trip Budget: where it comes from and what is
/// left of it. Then what the days so far cost.
class _Pool extends ConsumerWidget {
  const _Pool(this.budget, {required this.home});

  final TripBudget budget;

  /// The Default Currency, for the same totals the user thinks in.
  final String? home;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final b = budget;
    final currency = b.currency;
    // What a day-to-day Expense was worth in the Default Currency, day for
    // day, so it agrees with the Trip's own total.
    final other = home == null || home == currency
        ? null
        : ref
              .watch(tripTotalsProvider((tripId: b.trip.id, currency: home!)))
              .value;
    final inHome = other == null
        ? null
        : Money(
            dailySpending(
              b.trip,
              other,
              b.trip.start.plusDays(b.dayNumber - 1),
            ).take(b.dayNumber).fold(0, (sum, m) => sum + m.minorUnits),
            other.currency,
          );
    Money floor(Money m) => m.minorUnits < 0 ? Money(0, m.currency) : m;
    Widget row(String label, Money amount, {Key? key, bool over = false}) =>
        Row(
          key: key,
          spacing: 12,
          children: [
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.bodyMedium!.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            Expanded(
              child: Text(
                over
                    ? context.tr(
                        'amountOver',
                        args: [_line(context, ref, -amount)],
                      )
                    : _line(context, ref, amount),
                textAlign: TextAlign.end,
                style: theme.textTheme.bodyMedium!.copyWith(
                  color: over ? scheme.error : null,
                  fontWeight: over ? FontWeight.w600 : null,
                ),
              ),
            ),
          ],
        );
    final pool = b.pool, left = b.poolLeft;
    return Container(
      key: const Key('dailyPool'),
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 9,
        children: [
          if (pool != null && left != null) ...[
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 3,
              children: [
                row(context.tr('dailyPool'), pool, over: pool.minorUnits < 0),
                Text(
                  context.tr(
                    'dailyPoolOf',
                    args: [
                      _line(context, ref, b.trip.budget!),
                      _line(context, ref, floor(b.setAside)),
                    ],
                  ),
                  style: _muted(theme, 12),
                ),
              ],
            ),
            row(
              context.tr('leftInPool'),
              left,
              key: const Key('leftInPool'),
              over: left.minorUnits < 0,
            ),
            ProjectedBar(
              confirmed: pool.minorUnits <= 0
                  ? 0
                  : left.minorUnits / pool.minorUnits,
              projected: 0,
            ),
          ],
          row(context.tr('totalToDate'), floor(b.spentToDate)),
          if (inHome != null)
            Text(
              '≈ ${_line(context, ref, floor(inHome).rounded)}',
              key: const Key('totalToDateHome'),
              textAlign: TextAlign.end,
              style: _muted(theme, 12),
            ),
          row(context.tr('dailyAverage'), floor(b.dailyAverage)),
        ],
      ),
    );
  }
}
