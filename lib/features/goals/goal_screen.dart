import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_day.dart';
import '../../core/format_money.dart';
import '../../core/motion/page_route.dart';
import '../../core/number_marks.dart';
import '../../core/save_or_show_error.dart';
import '../../core/theme.dart';
import '../../core/widgets/account_sheet.dart';
import '../../core/widgets/big_money.dart';
import '../../core/widgets/day_field.dart';
import '../../core/widgets/dialogs.dart';
import '../../core/widgets/money_text.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/qirsh_sheet.dart';
import '../../core/widgets/rows.dart';
import '../../core/widgets/widgets.dart';
import '../../data/accounts_repository.dart';
import '../../data/database.dart';
import '../../data/providers.dart';
import '../../domain/account.dart';
import '../../domain/calendar_day.dart';
import '../../domain/entry_item.dart';
import '../../domain/goal.dart';
import '../../domain/money.dart';
import '../accounts/cash_wallet_sheet.dart';
import '../entries/add_entry_screen.dart';
import '../entries/edit_entry_screen.dart';
import '../entries/entries_providers.dart';
import '../reminders/reminder_permission.dart';
import 'goal_form_screen.dart';
import 'goal_use.dart';
import 'goal_widgets.dart';
import 'goals_providers.dart';

/// One Goal: what is saved, what this month needs, the ways to change a plan
/// that is behind, and the money that moved in and out.
class GoalScreen extends ConsumerWidget {
  const GoalScreen({super.key, required this.goalId});

  final String goalId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref
        .watch(goalProgressProvider)
        .where((g) => g.goal.id == goalId)
        .firstOrNull;
    final accounts = ref.watch(allBalancesProvider).value ?? [];
    final own = accounts
        .where((b) => b.account.id == progress?.goal.accountId)
        .firstOrNull;
    // Deleted, or not loaded yet.
    if (progress == null || own == null) return Scaffold(appBar: AppBar());

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = theme.textTheme.bodyMedium!.copyWith(
      fontSize: 13,
      color: scheme.onSurfaceVariant,
    );
    final say = GoalText(context, ref);
    final goal = progress.goal;
    final check = progress.check;
    final about = progress.converted;
    final parent = accounts
        .where((b) => b.account.id == goal.parentId)
        .firstOrNull
        ?.account;
    final short = progress.shortKept;
    final reached = check?.status == GoalStatus.reached;
    final moves = [
      for (final e in ref.watch(entryItemsProvider).value ?? <EntryItem>[])
        if (e.legs.any((l) => l.accountId == goal.accountId)) e,
    ];

    Future<void> replan(GoalPlan plan) => saveOrShowError(
      context,
      () => ref
          .read(goalsRepositoryProvider)
          .update(
            goal.id,
            name: goal.name,
            target: goal.target,
            date: plan.date,
            affordable: plan.affordable,
          ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(goal.name, maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(
              context.tr(
                switch (goal.every) {
                  null => parent == null ? 'goalAccountKept' : 'goalAccountIn',
                  GoalEvery.week =>
                    parent == null ? 'goalWeekly' : 'goalWeeklyIn',
                  GoalEvery.month =>
                    parent == null ? 'goalMonthly' : 'goalMonthlyIn',
                },
                args: [
                  if (parent != null)
                    isolate(accountPickerName(context, parent))
                  else if (goal.every == null)
                    progress.balance.currency
                  else
                    say.money(goal.target),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: muted,
            ),
          ],
        ),
        actions: [
          IconButton(
            key: const Key('editGoal'),
            tooltip: context.tr('editGoal'),
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.of(context).push(
              MotionPageRoute<void>(builder: (_) => GoalFormScreen(goal: goal)),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: BottomFade(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, kBottomFade + 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.end,
                      children: [
                        SectionCaption(switch (goal.every) {
                          null => context.tr('goalSaved'),
                          GoalEvery.week => context.tr(
                            'goalWeekOf',
                            args: [
                              say.span(
                                progress.periods.first.first,
                                progress.periods.first.last,
                              ),
                            ],
                          ),
                          GoalEvery.month => say.month(progress.today, of: 1),
                        }),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: GoalStatusLabel(progress.status),
                        ),
                      ],
                    ),
                    if (goal.every != null)
                      ..._periods(context, ref, progress, own.account, accounts)
                    else ...[
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            if (about && check != null)
                              Text(
                                '≈ ',
                                style: TextStyle(
                                  fontSize: 22,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            BigMoney(
                              key: const Key('goalSaved'),
                              check?.saved ?? progress.balance,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        context.tr(
                          'goalTargetBy',
                          args: [say.money(goal.target), say.day(goal.date!)],
                        ),
                        style: muted.copyWith(fontSize: 14),
                      ),
                      if (check != null) ...[
                        const SizedBox(height: 14),
                        GoalBar(check.saved, check.target, height: 8),
                      ],
                      if (about) _Holds(progress),
                      if (reached)
                        Padding(
                          padding: const EdgeInsets.only(top: 20),
                          child: _Card(
                            children: [
                              Text(
                                context.tr('goalSavedAll'),
                                style: theme.textTheme.bodyLarge!.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                context.tr(
                                  'goalUntilYouDecide',
                                  args: [isolate(goal.name)],
                                ),
                                style: muted.copyWith(fontSize: 14),
                              ),
                            ],
                          ),
                        )
                      else if (check != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 20),
                          child: check.isLate
                              ? _LateCard(
                                  progress,
                                  onDate: (date) => replan((
                                    date: date,
                                    affordable: goal.affordable,
                                  )),
                                )
                              : _MonthCard(progress),
                        ),
                      if (check != null &&
                          check.status == GoalStatus.behind &&
                          check.fixes(goal.affordable) != null) ...[
                        SectionCaption(context.tr('goalChangePlan')),
                        PlanFixes(
                          check: check,
                          affordable: goal.affordable!,
                          onPicked: replan,
                        ),
                      ],
                      SectionCaption(context.tr('goalTransfers')),
                      if (moves.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Text(
                            context.tr('goalNoTransfers'),
                            style: muted,
                          ),
                        )
                      else
                        InsetGroupedRows(
                          children: [
                            for (final e in moves)
                              _MoveRow(
                                e,
                                accountId: goal.accountId,
                                accounts: accounts,
                              ),
                          ],
                        ),
                      if (!reached || goal.trip != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 20),
                          child: InsetGroupedRows(
                            children: [
                              if (!reached) _notesRow(context, ref, goal),
                              if (goal.trip != null)
                                NavRow(
                                  key: const Key('goalTrip'),
                                  icon: Icons.flight_outlined,
                                  title: context.tr('goalForTrip'),
                                  value: tripLinkText(context, ref, goal.trip),
                                  onTap: () async {
                                    final picked = await pickTripLink(
                                      context,
                                      ref,
                                      goal.trip,
                                    );
                                    if (picked == null || !context.mounted) {
                                      return;
                                    }
                                    await saveOrShowError(
                                      context,
                                      () => ref
                                          .read(goalsRepositoryProvider)
                                          .link(goal.id, picked.value),
                                    );
                                  },
                                ),
                            ],
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Column(
                spacing: 10,
                children: reached
                    ? [
                        PillButton(
                          key: const Key('useGoal'),
                          label: context.tr('goalUse'),
                          onPressed: () async {
                            final used = await useGoal(context, ref, progress);
                            if (used && context.mounted) {
                              Navigator.of(context).pop();
                            }
                          },
                        ),
                        PillButton(
                          key: const Key('keepSaving'),
                          kind: PillKind.outlined,
                          label: context.tr('goalKeepSaving'),
                          onPressed: () {
                            final facts = ref
                                .read(goalsProvider)
                                .value
                                ?.where((f) => f.goal.id == goalId)
                                .firstOrNull;
                            if (facts == null) return;
                            showQirshSheet<void>(
                              context,
                              title: context.tr(
                                'goalKeepSavingFor',
                                args: [isolate(goal.name)],
                              ),
                              builder: (_) => KeepSavingSheet(facts: facts),
                            );
                          },
                        ),
                      ]
                    : [
                        PillButton(
                          key: const Key('putMoneyIn'),
                          label: short == null
                              ? context.tr('putMoneyIn')
                              : context.tr(
                                  'goalPutIn',
                                  args: [say.money(short)],
                                ),
                          onPressed: () => _putIn(context, goal, own.account, [
                            ?parent,
                            for (final b in accounts) b.account,
                          ], short),
                        ),
                        PillButton(
                          key: const Key('takeMoneyOut'),
                          kind: PillKind.outlined,
                          label: context.tr('takeMoneyOut'),
                          onPressed: progress.balance.minorUnits <= 0
                              ? null
                              : () => Navigator.of(context).push(
                                  MotionPageRoute<void>(
                                    builder: (_) => AddEntryScreen(
                                      account: own.account,
                                      startAsTransfer: true,
                                      moveTo: parent,
                                      moveTitle: goal.name,
                                    ),
                                  ),
                                ),
                        ),
                      ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// A Weekly or Monthly Goal: this period, the ones before it, and Stop.
  List<Widget> _periods(
    BuildContext context,
    WidgetRef ref,
    GoalProgress progress,
    Account own,
    List<AccountBalance> accounts,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final say = GoalText(context, ref);
    final muted = theme.textTheme.bodyMedium!.copyWith(
      fontSize: 14,
      color: scheme.onSurfaceVariant,
    );
    final week = progress.goal.every == GoalEvery.week;
    final about = progress.converted;
    final target = progress.goal.target;
    final arrived = progress.periods.first.arrived;
    final behind = progress.status == GoalStatus.behind;
    final saved = say.money(
      progress.saved ?? progress.balance,
      about: about && progress.saved != null,
    );
    return [
      if (arrived == null) ...[
        Text(context.tr('goalInAll', args: [saved]), style: muted),
        const SizedBox(height: 4),
        Text(context.tr('goalNoRate'), style: muted),
      ] else ...[
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              if (about)
                Text(
                  '≈ ',
                  style: TextStyle(
                    fontSize: 22,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              BigMoney(
                key: const Key('goalSaved'),
                arrived.minorUnits < 0 ? -arrived : arrived,
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          arrived.minorUnits < 0
              ? context.tr('goalTakenOutInAll', args: [saved])
              : context.tr('goalOfInAll', args: [say.money(target), saved]),
          style: muted,
        ),
        const SizedBox(height: 14),
        GoalBar(arrived, target, height: 8),
        const SizedBox(height: 14),
        Text(
          behind
              ? context.tr(
                  week ? 'goalShortWeek' : 'goalShortMonth',
                  args: [say.money(progress.short!, about: about)],
                )
              : context.tr(week ? 'goalArrivedWeek' : 'goalArrived'),
          style: theme.textTheme.bodyMedium!.copyWith(
            fontWeight: FontWeight.w600,
            color: behind ? scheme.error : goodNewsText(scheme),
          ),
        ),
      ],
      if (about) _Holds(progress),
      SectionCaption(context.tr(week ? 'goalWeeks' : 'goalMonths')),
      InsetGroupedRows(
        children: [
          for (final p in progress.periods) _PeriodRow(p, progress: progress),
        ],
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 10, 4, 20),
        child: Text(
          context.tr(week ? 'goalFreshWeek' : 'goalFreshMonth'),
          style: muted.copyWith(fontSize: 12),
        ),
      ),
      InsetGroupedRows(
        children: [
          _notesRow(context, ref, progress.goal),
          ActionRow(
            key: const Key('stopGoal'),
            icon: Icons.stop_outlined,
            label: context.tr('stopGoal'),
            onTap: () => _stop(context, ref, progress, own, accounts),
          ),
        ],
      ),
    ];
  }

  Widget _notesRow(BuildContext context, WidgetRef ref, Goal goal) =>
      GoalNotesRow(
        key: const Key('goalNotes'),
        every: goal.every,
        value: goal.notes,
        onChanged: (on) async {
          final saved = await saveOrShowError(
            context,
            () => ref.read(goalsRepositoryProvider).setNotes(goal.id, on),
          );
          if (saved && on && context.mounted) {
            await askToRemindOnce(context, ref);
          }
        },
      );

  /// Ends the Goal once all its money is moved where the user says.
  Future<void> _stop(
    BuildContext context,
    WidgetRef ref,
    GoalProgress progress,
    Account own,
    List<AccountBalance> accounts,
  ) async {
    final name = isolate(progress.goal.name);
    final title = context.tr('stopGoalTitle', args: [name]);
    final bool stopped;
    if (progress.balance.minorUnits > 0) {
      stopped =
          await showQirshSheet<DeleteWalletOutcome>(
            context,
            title: title,
            builder: (_) => MoveAllSheet(
              account: own,
              balance: progress.balance,
              goal: progress.goal,
            ),
          ) ==
          DeleteWalletOutcome.deleted;
    } else if (progress.balance.minorUnits < 0) {
      final put = await showBlockedDialog(
        context,
        title: context.tr('stopGoalBelowTitle', args: [name]),
        message: context.tr(
          'stopGoalBelow',
          args: [name, GoalText(context, ref).money(progress.balance)],
        ),
        actionLabel: context.tr('putMoneyIn'),
      );
      if (put && context.mounted) {
        _putIn(context, progress.goal, own, [
          for (final b in accounts) b.account,
        ], -progress.balance);
      }
      return;
    } else {
      final sure = await showConfirmDialog(
        context,
        title: title,
        message: context.tr('stopGoalEmpty'),
        confirmLabel: context.tr('stopGoalConfirm'),
      );
      if (!sure || !context.mounted) return;
      stopped = await saveOrShowError(
        context,
        () => ref.read(goalsRepositoryProvider).close(own.id, progress.today),
      );
    }
    if (stopped && context.mounted) Navigator.of(context).pop();
  }

  /// Opens the Transfer into [own], from the Account it is under, else from
  /// one in its currency, else as an Exchange, else from outside.
  void _putIn(
    BuildContext context,
    Goal goal,
    Account own,
    List<Account> accounts,
    Money? amount,
  ) {
    final from = [
      for (final a in accounts)
        if (a.type != AccountType.creditCard &&
            a.type != AccountType.goalAccount)
          a,
    ];
    Navigator.of(context).push(
      MotionPageRoute<void>(
        builder: (_) => AddEntryScreen(
          account:
              from.where((a) => a.currency == own.currency).firstOrNull ??
              from.firstOrNull ??
              own,
          startAsTransfer: true,
          moveTo: own,
          moveAmount: amount,
          moveTitle: goal.name,
        ),
      ),
    );
  }
}

/// One week or month: what arrived of its amount, and how that went.
class _PeriodRow extends ConsumerWidget {
  const _PeriodRow(this.period, {required this.progress});

  final GoalPeriod period;
  final GoalProgress progress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final say = GoalText(context, ref);
    final arrived = period.arrived;
    final now = identical(period, progress.periods.first);
    final (word, colour) = arrived == null
        ? ('goalStatus.unknown', scheme.onSurfaceVariant)
        : period.isMet
        ? ('goalStatus.onTrack', goodNewsText(scheme))
        : now
        ? ('goalInProgress', scheme.error)
        : ('goalMissed', scheme.onSurfaceVariant);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  progress.goal.every == GoalEvery.week
                      ? say.span(period.first, period.last)
                      : formatMonth(
                          period.first,
                          Localizations.localeOf(context).toLanguageTag(),
                          now: progress.today,
                          arabicIndicDigits: ref.arabicIndic,
                        ),
                  style: theme.textTheme.bodyMedium,
                ),
                if (arrived != null)
                  Text(
                    say.of(arrived, period.amount, about: progress.converted),
                    style: theme.textTheme.bodySmall!.copyWith(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          Text(
            context.tr(word),
            style: theme.textTheme.bodySmall!.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: colour,
            ),
          ),
        ],
      ),
    );
  }
}

/// What a Goal in another currency really holds, and the rate it is shown at.
class _Holds extends ConsumerWidget {
  const _Holds(this.progress);

  final GoalProgress progress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rate = progress.rate;
    final theme = Theme.of(context);
    Widget part(String caption, Widget value) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr(caption),
          style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
        ),
        value,
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: InsetGroupedRows(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 12,
              runSpacing: 8,
              children: [
                part(
                  'goalHolds',
                  MoneyText(
                    progress.balance,
                    style: theme.textTheme.bodyMedium!.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (rate == null)
                  Text(context.tr('goalNoRate'))
                else
                  part(
                    'goalLatestRate',
                    Text(
                      rateMoneyLine(
                        progress.goal.target.currency,
                        rate.inverse(),
                        progress.balance.currency,
                        arabicIndic: ref.arabicIndic,
                        marks: ref.marks,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// This month's needed amount and how much of it has arrived.
class _MonthCard extends ConsumerWidget {
  const _MonthCard(this.progress);

  final GoalProgress progress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final say = GoalText(context, ref);
    final check = progress.check!;
    final about = progress.converted;
    final behind = check.status == GoalStatus.behind;
    final first = check.today.firstOfMonth;
    return _Card(
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            Text(
              say.month(first, of: 1).toUpperCase(),
              style: theme.textTheme.labelSmall!.copyWith(
                fontSize: 11,
                color: scheme.onSurfaceVariant,
              ),
            ),
            Text(
              say.of(check.arrived, check.needed, about: about),
              style: theme.textTheme.bodyMedium!.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        GoalBar(check.arrived, check.needed),
        const SizedBox(height: 10),
        Text(
          behind
              ? context.tr(
                  'goalShortMonth',
                  args: [say.money(check.short, about: about)],
                )
              : context.tr('goalArrived'),
          style: theme.textTheme.bodyMedium!.copyWith(
            fontWeight: FontWeight.w600,
            color: behind ? scheme.error : goodNewsText(scheme),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          context.plural(
            'goalSet',
            check.months,
            args: [say.day(first, year: false)],
            namedArgs: {
              'left': say.money(check.leftAtStart, about: about),
              'months': ref.digits('${check.months}'),
              'first': say.month(first, of: check.months),
              'last': say.month(check.date, of: check.months),
            },
          ),
          style: theme.textTheme.bodySmall!.copyWith(
            fontSize: 12,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// Past its date with money still missing: what is left, and a new date.
class _LateCard extends ConsumerWidget {
  const _LateCard(this.progress, {required this.onDate});

  final GoalProgress progress;
  final ValueChanged<CalendarDay> onDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final say = GoalText(context, ref);
    final check = progress.check!;
    return _Card(
      children: [
        Text(
          context.tr(
            'goalLeft',
            args: [say.money(check.left, about: progress.converted)],
          ),
          style: theme.textTheme.bodyLarge!.copyWith(
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.error,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          context.tr('goalLateBody', args: [say.day(check.date)]),
          style: theme.textTheme.bodyMedium!.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 14),
        PillButton(
          key: const Key('pickNewDate'),
          kind: PillKind.outlined,
          icon: Icons.calendar_today_outlined,
          label: context.tr('goalPickDate'),
          onPressed: () async {
            final date = await pickDay(
              context,
              check.today,
              first: check.today,
            );
            if (date != null && context.mounted) onDate(date);
          },
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(28),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}

/// Money that moved in or out of the Goal: "From CIB" and its day.
class _MoveRow extends ConsumerWidget {
  const _MoveRow(this.entry, {required this.accountId, required this.accounts});

  final EntryItem entry;
  final String accountId;
  final List<AccountBalance> accounts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final amount = entry.legs
        .firstWhere((l) => l.accountId == accountId)
        .amount;
    final goesIn = amount.minorUnits > 0;
    final otherId = entry.legs
        .where((l) => l.accountId != accountId)
        .firstOrNull
        ?.accountId;
    final other = accounts
        .where((b) => b.account.id == otherId)
        .firstOrNull
        ?.account;
    final day = entry.paidDate;
    return InkWell(
      key: Key('goalMove.${entry.id}'),
      onTap: () => Navigator.of(context).push(
        MotionPageRoute<void>(builder: (_) => EditEntryScreen(entry: entry)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Icon(
              goesIn ? Icons.vertical_align_bottom : Icons.vertical_align_top,
              size: 18,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    // An Account since deleted has no name to give.
                    otherId != null && other == null
                        ? entry.title
                        : context.tr(
                            goesIn ? 'goalFrom' : 'goalTo',
                            args: [
                              other == null
                                  ? context.tr('external')
                                  : isolate(accountPickerName(context, other)),
                            ],
                          ),
                    style: theme.textTheme.bodyMedium,
                  ),
                  Text(
                    formatDay(
                      DateTime(day.year, day.month, day.day),
                      Localizations.localeOf(context).toLanguageTag(),
                      arabicIndicDigits: ref.arabicIndic,
                    ),
                    style: theme.textTheme.bodySmall!.copyWith(
                      fontSize: 12,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            OneLineMoney(goesIn ? amount : -amount),
          ],
        ),
      ),
    );
  }
}
