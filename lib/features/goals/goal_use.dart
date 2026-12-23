import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format_money.dart';
import '../../core/number_marks.dart';
import '../../core/save_or_show_error.dart';
import '../../core/widgets/amount_restyler.dart';
import '../../core/widgets/captioned_field.dart';
import '../../core/widgets/day_field.dart';
import '../../core/widgets/hero_amount_field.dart';
import '../../core/widgets/picker_sheet.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/qirsh_sheet.dart';
import '../../data/goals_repository.dart';
import '../../data/providers.dart';
import '../../domain/calendar_day.dart';
import '../../domain/money.dart';
import '../../domain/trip.dart';
import '../accounts/cash_wallet_sheet.dart';
import '../budgets/budgets_providers.dart';
import '../entries/entries_providers.dart';
import '../trips/trips_providers.dart';
import 'goal_widgets.dart';
import 'goals_providers.dart';

/// Asks where the whole balance of a Goal goes, then moves it there and ends
/// the Goal (ADR 0053). [starting] is the Trip whose start asks. True once
/// that is done.
Future<bool> useGoal(
  BuildContext context,
  WidgetRef ref,
  GoalProgress progress, {
  Trip? starting,
}) async {
  final goal = progress.goal;
  final own = (ref.read(allBalancesProvider).value ?? [])
      .where((b) => b.account.id == goal.accountId)
      .firstOrNull;
  if (own == null) return false;
  final name = isolate(goal.name);
  final done = await showQirshSheet<DeleteWalletOutcome>(
    context,
    title: starting?.start == progress.today
        ? context.tr('tripStartsToday', args: [isolate(starting!.name)])
        : context.tr('goalUseTitle', args: [name]),
    builder: (_) => MoveAllSheet(
      account: own.account,
      balance: own.balance,
      goal: goal,
      use: (
        reached: progress.status == GoalStatus.reached,
        intro: starting == null
            ? null
            : context.tr('goalReadyForTrip', args: [name]),
      ),
    ),
  );
  return done == DeleteWalletOutcome.deleted;
}

/// The Goal to use on the Trip that is on, if it hasn't been asked about.
final goalToUseOnTripProvider = Provider<({GoalProgress goal, Trip trip})?>((
  ref,
) {
  final trip = ref.watch(activeTripProvider);
  if (trip == null) return null;
  final goal = ref
      .watch(goalProgressProvider)
      .where(
        (g) =>
            g.goal.trip?.tripId == trip.id &&
            g.goal.askedTripId != trip.id &&
            g.balance.minorUnits > 0,
      )
      .firstOrNull;
  return goal == null ? null : (goal: goal, trip: trip);
});

/// Around the tabs: once a Trip has started, asks to use the Goal that is for
/// it. It asks once, and only when no other screen is open.
class TripStartListener extends ConsumerStatefulWidget {
  const TripStartListener({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<TripStartListener> createState() => _TripStartListenerState();
}

class _TripStartListenerState extends ConsumerState<TripStartListener> {
  bool _asking = false;

  /// The Goals and Trips asked about since the start: closing the sheet comes
  /// before the database says so.
  final _asked = <(String, String)>{};

  Future<void> _ask() async {
    final due = ref.read(goalToUseOnTripProvider);
    if (due == null ||
        !(ModalRoute.of(context)?.isCurrent ?? true) ||
        !_asked.add((due.goal.goal.id, due.trip.id))) {
      _asking = false;
      return;
    }
    final used = await useGoal(context, ref, due.goal, starting: due.trip);
    if (!used && mounted) {
      await saveOrShowError(
        context,
        () => ref
            .read(goalsRepositoryProvider)
            .tripAsked(due.goal.goal.id, due.trip.id),
      );
    }
    _asking = false;
  }

  @override
  Widget build(BuildContext context) {
    final due = ref.watch(goalToUseOnTripProvider);
    final loaded = ref.watch(allBalancesProvider).hasValue;
    final front = ModalRoute.of(context)?.isCurrent ?? true;
    if (due != null &&
        loaded &&
        front &&
        !_asking &&
        !_asked.contains((due.goal.goal.id, due.trip.id))) {
      _asking = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _ask();
      });
    }
    return widget.child;
  }
}

/// [link], with a Trip that was deleted since as one not created yet.
TripLink? liveTripLink(WidgetRef ref, TripLink? link) {
  final trips = ref.watch(tripsProvider).value;
  return link == null || trips == null || trips.any((t) => t.id == link.tripId)
      ? link
      : (tripId: null);
}

/// "None", "Not created yet", or the Trip's name.
String tripLinkText(BuildContext context, WidgetRef ref, TripLink? link) {
  final live = liveTripLink(ref, link);
  if (live == null) return context.tr('goalNoTrip');
  final trip = (ref.watch(tripsProvider).value ?? <Trip>[])
      .where((t) => t.id == live.tripId)
      .firstOrNull;
  return trip == null ? context.tr('goalTripLater') : isolate(trip.name);
}

/// Picks the Trip a Goal is for, among those that aren't over.
Future<({TripLink? value})?> pickTripLink(
  BuildContext context,
  WidgetRef ref,
  TripLink? selected,
) {
  final today = ref.read(currentMonthDayProvider);
  final trips = ref.read(tripsProvider).value ?? <Trip>[];
  return showPickerSheet<TripLink?>(
    context,
    title: context.tr('goalForTrip'),
    selected: trips.any((t) => t.id == selected?.tripId) || selected == null
        ? selected
        : (tripId: null),
    options: [
      (value: null, label: context.tr('goalNoTrip'), leading: null),
      (
        value: (tripId: null),
        label: context.tr('goalTripLater'),
        leading: null,
      ),
      for (final t in trips)
        if (!t.isPast(today) || t.id == selected?.tripId)
          (value: (tripId: t.id), label: t.name, leading: null),
    ],
  );
}

/// Keeps a Reached Goal going: a higher target by a new date. What is saved
/// stays.
class KeepSavingSheet extends ConsumerStatefulWidget {
  const KeepSavingSheet({super.key, required this.facts});

  final GoalFacts facts;

  @override
  ConsumerState<KeepSavingSheet> createState() => _KeepSavingSheetState();
}

class _KeepSavingSheetState extends ConsumerState<KeepSavingSheet> {
  late final Goal _goal = widget.facts.goal;
  late final _target = TextEditingController(
    text: ref.amountText(_goal.target),
  );
  late CalendarDay? _date = _goal.date! < ref.read(currentMonthDayProvider)
      ? null
      : _goal.date;
  bool _saving = false;

  @override
  void dispose() {
    _target.dispose();
    super.dispose();
  }

  Future<void> _save(Money target, CalendarDay date) async {
    setState(() => _saving = true);
    final saved = await saveOrShowError(
      context,
      () => ref
          .read(goalsRepositoryProvider)
          .update(
            _goal.id,
            name: _goal.name,
            target: target,
            date: date,
            affordable: _goal.affordable,
          ),
    );
    if (!mounted) return;
    if (saved) {
      Navigator.of(context).pop();
    } else {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium!.copyWith(
      fontSize: 13,
      color: theme.colorScheme.onSurfaceVariant,
    );
    final say = GoalText(context, ref);
    final currency = _goal.target.currency;
    final today = ref.watch(currentMonthDayProvider);
    final target = ref.parseMoney(_target.text, currency);
    final date = _date;
    final higher =
        target != null && target.minorUnits > _goal.target.minorUnits;
    final facts = widget.facts;
    final check = !higher || date == null
        ? null
        : goalProgress((key) => ref.watch(dayRateProvider(key)).value?.rate, (
            goal: Goal(
              id: _goal.id,
              name: _goal.name,
              accountId: _goal.accountId,
              target: target,
              date: date,
            ),
            balance: facts.balance,
            start: facts.start,
            arrived: facts.arrived,
            moves: const [],
          ), today).check;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CaptionedField(
            caption: context.tr('goalNewTarget'),
            child: AmountRestyler(
              controller: _target,
              currency: currency,
              onRestyled: () => setState(() {}),
              child: TextFormField(
                key: const Key('newTarget'),
                controller: _target,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [ref.moneyFormatter(currency)],
                textDirection: TextDirection.ltr,
                textAlign: numberAlign(context),
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  prefixIcon: CurrencyPrefix(currency),
                  prefixIconConstraints: const BoxConstraints(),
                ),
              ),
            ),
          ),
          DayField(
            key: const Key('newDate'),
            caption: context.tr('goalNewDate'),
            day: date,
            first: today,
            year: true,
            icon: Icons.calendar_today_outlined,
            onPicked: (day) => setState(() => _date = day),
          ),
          const SizedBox(height: 14),
          if (check != null && check.needed.minorUnits > 0) ...[
            Text(
              context.tr('goalNeeds', args: [say.money(check.needed)]),
              style: theme.textTheme.bodyLarge!.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
          ],
          Text(
            [
              if (check != null) '${say.months(check)}.',
              context.tr('goalStays', args: [say.money(facts.balance)]),
            ].join(' '),
            style: muted,
          ),
          const SizedBox(height: 18),
          PillButton(
            key: const Key('saveKeepSaving'),
            label: context.tr('goalKeepSaving'),
            // Still Reached with what it holds: nothing more to save.
            onPressed:
                higher &&
                    date != null &&
                    check?.status != GoalStatus.reached &&
                    !_saving
                ? () => _save(target, date)
                : null,
          ),
          const SizedBox(height: 4),
          PillButton(
            kind: PillKind.ghost,
            label: context.tr('cancel'),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}
