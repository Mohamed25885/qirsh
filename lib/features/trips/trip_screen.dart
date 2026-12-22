import 'dart:math';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_money.dart';
import '../../core/motion/page_route.dart';
import '../../core/number_marks.dart';
import '../../core/save_or_show_error.dart';
import '../../core/theme.dart';
import '../../core/widgets/big_money.dart';
import '../../core/widgets/money_text.dart';
import '../../core/widgets/rows.dart';
import '../../core/widgets/widgets.dart';
import '../../data/providers.dart';
import '../../domain/entry_item.dart';
import '../../domain/money.dart';
import '../../domain/trip.dart';
import '../../domain/trip_budget.dart';
import '../entries/edit_entry_screen.dart';
import '../entries/entries_feed.dart';
import '../entries/entries_providers.dart';
import '../entries/entry_actions.dart';
import '../entries/entry_undo.dart';
import '../budgets/budgets_providers.dart';
import 'end_trip_screen.dart';
import 'trip_form_screen.dart';
import 'trip_summary_view.dart';
import 'trip_text.dart';
import 'trips_providers.dart';

/// One Trip: what it cost against its Trip Budget, what of it was spent
/// before leaving and on One-offs, and its Entries. A Past Trip shows its
/// summary (canvas PastTrip): what was saved, each day, by Category and by
/// country.
class TripScreen extends ConsumerWidget {
  const TripScreen({super.key, required this.tripId});

  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trip = (ref.watch(tripsProvider).value ?? [])
        .where((t) => t.id == tripId)
        .firstOrNull;
    if (trip == null) return Scaffold(appBar: AppBar());
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium!.copyWith(
      fontSize: 13,
      color: theme.colorScheme.onSurfaceVariant,
    );
    final home = ref.watch(settingsProvider).value?.defaultCurrency;
    final own = trip.currency;
    final totals = ref
        .watch(tripTotalsProvider((tripId: tripId, currency: own)))
        .value;
    final inHome = home == null || home == own
        ? null
        : ref.watch(tripTotalsProvider((tripId: tripId, currency: home))).value;
    final entries = [
      for (final e in ref.watch(entryItemsProvider).value ?? <EntryItem>[])
        if (e.tripId == tripId) e,
    ];
    String money(Money m) => moneyShortLine(
      m,
      Localizations.localeOf(context).toLanguageTag(),
      arabicIndic: ref.arabicIndic,
      marks: ref.marks,
    );
    // Refunds above spending leave nothing spent, not less than nothing.
    Money spent(TripTotals t) =>
        t.total.minorUnits < 0 ? Money(0, t.currency) : t.total;
    final uncounted = max(totals?.uncounted ?? 0, inHome?.uncounted ?? 0);
    final today = ref.watch(currentMonthDayProvider);
    final past = trip.isPast(today);
    final budget = trip.budget, daily = trip.dailyBudget;
    // Without a Trip Budget, a Past Trip is held to its Daily Budget.
    final standing = totals == null || budget != null || !past
        ? null
        : TripBudget(trip, totals, trip.lastDay!);
    final left = totals != null && budget != null
        ? Money(budget.minorUnits - spent(totals).minorUnits, own)
        : standing == null
        ? null
        : Money(standing.saved.minorUnits - standing.over.minorUnits, own);
    final notes = [
      if (uncounted > 0)
        context.tr('entriesNotCounted', args: [ref.digits('$uncounted')]),
      if (totals?.approximate == true || inHome?.approximate == true)
        context.tr('olderRateNote'),
    ];

    return Scaffold(
      appBar: AppBar(
        title: past
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(trip.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text(
                    [
                      ref.digits(context.plural(
                          'dayCount',
                          trip.start.daysUntil(trip.lastDay!) + 1,
                        )),
                      context.tr('pastTrip'),
                    ].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: muted,
                  ),
                ],
              )
            : Text(trip.name),
        actions: [
          IconButton(
            key: const Key('editTrip'),
            tooltip: context.tr('editTrip'),
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.of(context).push(
              MotionPageRoute<void>(builder: (_) => TripFormScreen(trip: trip)),
            ),
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverList.list(
              children: [
                Text(tripDates(context, ref, trip), style: muted),
                SectionCaption(context.tr('tripTotal')),
                if (totals != null)
                  BigMoney(
                    spent(totals),
                    key: const Key('tripTotal'),
                    size: 44,
                  ),
                if (inHome != null)
                  Text(
                    '≈ ${money(spent(inHome))}',
                    key: const Key('tripTotalHome'),
                    style: muted,
                  ),
                if (past && budget != null)
                  Text(
                    context.tr('ofTripBudget', args: [money(budget)]),
                    style: muted,
                  ),
                if (daily != null)
                  Text(
                    context.tr('dailyBudgetLine', args: [money(daily)]),
                    style: muted,
                  ),
                // Spent to the last cent, there is nothing to say.
                if (left != null && !(past && left.minorUnits == 0))
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      past
                          ? context.tr(
                              left.minorUnits < 0
                                  ? 'tripOverBudget'
                                  : 'tripUnderBudget',
                              args: [money(left.minorUnits < 0 ? -left : left)],
                            )
                          : context.tr(
                              left.minorUnits < 0 ? 'tripOver' : 'tripLeft',
                              args: [
                                money(left.minorUnits < 0 ? -left : left),
                                money(budget!),
                              ],
                            ),
                      key: const Key('tripStanding'),
                      style: left.minorUnits < 0
                          ? theme.textTheme.bodyMedium!.copyWith(
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.error,
                            )
                          : past && left.minorUnits > 0
                          ? theme.textTheme.bodyMedium!.copyWith(
                              fontWeight: FontWeight.w600,
                              color: goodNewsText(theme.colorScheme),
                            )
                          : theme.textTheme.bodyMedium,
                    ),
                  ),
                for (final note in notes)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(note, style: muted),
                  ),
                if (past) ...[
                  if (trip.endedOn == null &&
                      ref.watch(tripLeftoversProvider(tripId)).isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: InsetGroupedRows(
                        children: [
                          NavRow(
                            key: const Key('endTripRow'),
                            icon: Icons.payments_outlined,
                            title: context.tr('endTrip'),
                            subtitle: context.tr('tripCashLeft'),
                            onTap: () => openEndTrip(context, trip),
                          ),
                        ],
                      ),
                    ),
                  if (trip.endedOn != null &&
                      (trip.end == null || today <= trip.end!))
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: InsetGroupedRows(
                        children: [
                          NavRow(
                            key: const Key('resumeTrip'),
                            icon: Icons.flight_takeoff,
                            title: context.tr('resumeTrip'),
                            subtitle: context.tr(
                              trip.end == null
                                  ? 'resumeOpenTripNote'
                                  : 'resumeTripNote',
                            ),
                            onTap: () => saveOrShowError(
                              context,
                              () => ref
                                  .read(tripsRepositoryProvider)
                                  .resume(tripId),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (totals != null) TripSummary(trip: trip, totals: totals),
                ],
                const SizedBox(height: 16),
                if (totals != null)
                  InsetGroupedRows(
                    children: [
                      for (final (part, label) in [
                        (TripPart.preTrip, 'preTripExpenses'),
                        (TripPart.oneOff, 'oneOffs'),
                        (TripPart.daily, 'dayToDay'),
                      ])
                        _PartRow(
                          key: Key('part.${part.name}'),
                          label: context.tr(label),
                          amount: totals.of(part),
                        ),
                    ],
                  ),
              ],
            ),
          ),
          SliverEntriesFeed(
            items: entries,
            onSwipeDelete: (e) => deleteEntryWithUndo(context, ref, e.id),
            onLongPress: (e) => showEntryActions(context, ref, e),
            onTap: (e) => Navigator.of(context).push(
              MotionPageRoute<void>(builder: (_) => EditEntryScreen(entry: e)),
            ),
          ),
          if (entries.isEmpty)
            SliverToBoxAdapter(child: emptyNote(context, 'noTripEntries')),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }
}

class _PartRow extends StatelessWidget {
  const _PartRow({super.key, required this.label, required this.amount});

  final String label;
  final Money amount;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyLarge;
    // Refunds above spending are money back, said in words, as on Home.
    final back = amount.minorUnits < 0;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          const SizedBox(width: 12),
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: MoneyText(back ? -amount : amount, style: style),
            ),
          ),
          if (back) ...[
            const SizedBox(width: 6),
            Text(context.tr('moneyBack'), style: style),
          ],
        ],
      ),
    );
  }
}
