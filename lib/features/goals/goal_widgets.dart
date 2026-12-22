import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_day.dart';
import '../../core/format_money.dart';
import '../../core/motion/page_route.dart';
import '../../core/local_notifications.dart';
import '../../core/number_marks.dart';
import '../../core/theme.dart';
import '../../core/widgets/account_sheet.dart';
import '../../core/widgets/info_banner.dart';
import '../../core/widgets/projected_bar.dart';
import '../../core/widgets/rows.dart';
import '../../domain/account.dart';
import '../../domain/calendar_day.dart';
import '../../domain/goal.dart';
import '../../domain/money.dart';
import '../../domain/reminders.dart';
import 'goal_screen.dart';
import 'goals_providers.dart';

/// Says a Goal's amounts and days in the phone's language and digits.
/// The switch of a Goal's notifications (ADR 0054). [put] is what a Weekly or
/// Monthly one would say, once that is known.
class GoalNotesRow extends ConsumerWidget {
  const GoalNotesRow({
    super.key,
    required this.every,
    required this.value,
    required this.onChanged,
    this.put,
  });

  final GoalEvery? every;
  final bool value;
  final ValueChanged<bool> onChanged;
  final ({String name, Money amount})? put;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final day = switch (every) {
      GoalEvery.week => context.tr(
        'goalRemindWeekday',
        args: [GoalText(context, ref).weekday(ref.watch(firstWeekdayProvider))],
      ),
      GoalEvery.month => ref.digits(context.tr('goalRemindFirst')),
      null => context.tr('goalNoteHint'),
    };
    return ToggleRow(
      title: context.tr(switch (every) {
        GoalEvery.week => 'goalRemindWeek',
        GoalEvery.month => 'goalRemindMonth',
        null => 'goalNote',
      }),
      subtitle: put == null
          ? day
          : context.tr(
              'goalRemindSays',
              args: [
                day,
                goalLineText(
                  (
                    goalId: '',
                    kind: GoalLineKind.put,
                    amount: put!.amount,
                    about: false,
                    target: null,
                    percent: 0,
                  ),
                  put!.name,
                  arabicIndic: ref.arabicIndic,
                  marks: ref.marks,
                ),
              ],
            ),
      value: value,
      onChanged: onChanged,
    );
  }
}

class GoalText {
  GoalText(this.context, this.ref);

  final BuildContext context;
  final WidgetRef ref;

  String get _locale => Localizations.localeOf(context).toLanguageTag();

  /// "EGP 14,000"; "≈ USD 500" when [about]. An amount below zero says so.
  String money(Money money, {bool about = false}) {
    final line = moneyShortLine(
      money,
      _locale,
      arabicIndic: ref.arabicIndic,
      marks: ref.marks,
    );
    return '${about ? '≈ ' : ''}$line'
        '${money.minorUnits < 0 ? ' ${context.tr('belowZero')}' : ''}';
  }

  /// "20,000", after an amount that has said the currency.
  String number(Money money) =>
      '$ltrIsolateStart'
      '${moneyShortNumber(money, arabicIndic: ref.arabicIndic, marks: ref.marks)}'
      '$ltrIsolateEnd';

  /// "EGP 300 of 500", or "EGP 100 taken out" when more left than came in.
  String of(Money arrived, Money target, {bool about = false}) =>
      arrived.minorUnits < 0
      ? context.tr('goalTakenOut', args: [money(-arrived, about: about)])
      : context.tr(
          'goalOf',
          args: [
            money(arrived, about: about),
            number(target),
          ],
        );

  /// "Mar 22, 2027", or without its year.
  String day(CalendarDay day, {bool year = true}) => formatShortDay(
    DateTime(day.year, day.month, day.day),
    _locale,
    year: year,
    arabicIndicDigits: ref.arabicIndic,
  );

  /// "Dec 19–25".
  String span(CalendarDay first, CalendarDay last) =>
      formatDaySpan(first, last, _locale, arabicIndicDigits: ref.arabicIndic);

  /// "Saturday", from [DateTime.saturday].
  String weekday(int day) =>
      DateFormat.EEEE(_locale).format(DateTime(2024, 1, day));

  /// "March", or "March 2028" when the months [of] a plan go past a year.
  String month(CalendarDay day, {required int of}) => formatMonth(
    day,
    _locale,
    now: of > 12 ? CalendarDay(day.year - 1, 1, 1) : day,
    arabicIndicDigits: ref.arabicIndic,
  );

  /// "7 months, December and June included".
  String months(GoalCheck check) => ref.digits(
    context.plural(
      'goalNeedsMonths',
      check.months,
      namedArgs: {
        'first': month(check.today, of: check.months),
        'last': month(check.date, of: check.months),
      },
    ),
  );
}

/// How a Goal stands, in a word with an icon: green when on track or reached,
/// amber when behind, muted without a rate.
class GoalStatusLabel extends StatelessWidget {
  const GoalStatusLabel(this.status, {super.key});

  final GoalStatus? status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (colour, icon) = switch (status) {
      GoalStatus.behind => (theme.colorScheme.error, Icons.schedule),
      null => (theme.colorScheme.onSurfaceVariant, Icons.help_outline),
      _ => (goodNewsText(theme.colorScheme), Icons.check),
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        Icon(icon, size: 16, color: colour),
        Flexible(
          child: Text(
            context.tr('goalStatus.${status?.name ?? 'unknown'}'),
            style: theme.textTheme.bodySmall!.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: colour,
            ),
          ),
        ),
      ],
    );
  }
}

/// How much of [target] is [saved], always in primary: only words turn green
/// or amber.
class GoalBar extends StatelessWidget {
  const GoalBar(this.saved, this.target, {super.key, this.height = 6});

  final Money saved;
  final Money target;
  final double height;

  @override
  Widget build(BuildContext context) => ProjectedBar(
    confirmed: target.minorUnits <= 0
        ? (saved.minorUnits < 0 ? 0 : 1)
        : saved.minorUnits / target.minorUnits,
    projected: 0,
    height: height,
  );
}

/// The Goal icon in its 40 px tile, [muted] for a Past Goal.
class GoalTile extends StatelessWidget {
  const GoalTile({super.key, this.muted = false});

  final bool muted;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colour = muted ? scheme.onSurfaceVariant : scheme.primary;
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: colour.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        accountIcon(AccountType.goalAccount),
        size: 20,
        color: colour,
      ),
    );
  }
}

/// A Goal on Home and in the Goals list: its name and status, how much of the
/// target is saved, and one line about this month. Opens the Goal.
class GoalCard extends ConsumerWidget {
  const GoalCard(this.progress, {super.key});

  final GoalProgress progress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final say = GoalText(context, ref);
    final goal = progress.goal;
    final check = progress.check;
    final about = progress.converted;
    final muted = theme.textTheme.bodyMedium!.copyWith(
      fontSize: 13,
      color: scheme.onSurfaceVariant,
    );
    final line = theme.textTheme.bodyMedium!.copyWith(fontSize: 13);
    final amber = line.copyWith(
      fontWeight: FontWeight.w600,
      color: scheme.error,
    );
    return InkWell(
      key: Key('goal.${goal.id}'),
      onTap: () => openGoal(context, goal.id),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            const GoalTile(),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    children: [
                      Text(
                        goal.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyLarge!.copyWith(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      GoalStatusLabel(progress.status),
                    ],
                  ),
                  const SizedBox(height: 2),
                  if (goal.every != null)
                    ..._period(context, say, muted, line, amber)
                  else ...[
                    Text(switch (check) {
                      // Only what it really holds, beside its target.
                      null => context.tr(
                        'goalOfBy',
                        args: [
                          say.money(progress.balance),
                          say.money(goal.target),
                          say.day(goal.date!),
                        ],
                      ),
                      GoalCheck(status: GoalStatus.reached) => context.tr(
                        'goalOf',
                        args: [
                          say.money(check.saved, about: about),
                          say.number(goal.target),
                        ],
                      ),
                      _ => context.tr(
                        check.isLate ? 'goalOfDue' : 'goalOfBy',
                        args: [
                          say.money(check.saved, about: about),
                          say.number(goal.target),
                          say.day(goal.date!),
                        ],
                      ),
                    }, style: muted),
                    if (check == null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(context.tr('goalNoRate'), style: muted),
                      )
                    else ...[
                      const SizedBox(height: 8),
                      GoalBar(check.saved, check.target),
                      ...[
                        const SizedBox(height: 8),
                        if (check.status == GoalStatus.reached)
                          Text(
                            context.tr('goalUseOrKeep'),
                            style: line.copyWith(
                              fontWeight: FontWeight.w600,
                              color: scheme.primary,
                            ),
                          )
                        else if (check.isLate)
                          Text.rich(
                            TextSpan(
                              text: context.tr(
                                'goalLeft',
                                args: [say.money(check.left, about: about)],
                              ),
                              style: amber,
                              children: [
                                TextSpan(text: ' · ', style: muted),
                                TextSpan(
                                  text: context.tr('goalPickDate'),
                                  style: amber.copyWith(color: scheme.primary),
                                ),
                              ],
                            ),
                          )
                        else if (check.status == GoalStatus.behind)
                          Text(
                            context.tr(
                              'goalShortMonth',
                              args: [say.money(check.short, about: about)],
                            ),
                            style: amber,
                          )
                        else
                          Text(
                            context.tr(
                              'goalThisMonth',
                              args: [
                                say.money(check.arrived, about: about),
                                say.number(check.needed),
                              ],
                            ),
                            style: line,
                          ),
                      ],
                    ],
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// This week or month only: the total sits under it.
  List<Widget> _period(
    BuildContext context,
    GoalText say,
    TextStyle muted,
    TextStyle line,
    TextStyle amber,
  ) {
    final week = progress.goal.every == GoalEvery.week;
    final arrived = progress.periods.first.arrived;
    final target = progress.goal.target;
    final about = progress.converted;
    return [
      if (arrived == null)
        Text(context.tr('goalNoRate'), style: muted)
      else ...[
        Text(
          arrived.minorUnits < 0
              ? say.of(arrived, target, about: about)
              : context.tr(
                  week ? 'goalThisWeek' : 'goalThisMonth',
                  args: [
                    say.money(arrived, about: about),
                    say.number(target),
                  ],
                ),
          style: muted,
        ),
        const SizedBox(height: 8),
        GoalBar(arrived, target),
      ],
      const SizedBox(height: 8),
      if (progress.status == GoalStatus.behind)
        Text(
          context.tr(
            week ? 'goalShortWeek' : 'goalShortMonth',
            args: [say.money(progress.short!, about: about)],
          ),
          style: amber,
        ),
      Text(
        context.tr(
          'goalInAll',
          args: [
            say.money(
              progress.saved ?? progress.balance,
              about: about && progress.saved != null,
            ),
          ],
        ),
        style: muted,
      ),
    ];
  }
}

/// One way to make a plan add up: an outlined button with the fix and what it
/// means.
class PlanFixRow extends StatelessWidget {
  const PlanFixRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      button: true,
      child: Material(
        color: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: scheme.outline),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              spacing: 12,
              children: [
                Icon(icon, size: 20, color: scheme.primary),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.bodyLarge!.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodySmall!.copyWith(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: scheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The plan a Goal is saved with.
typedef GoalPlan = ({CalendarDay date, Money? affordable});

/// The two fixes for [check]'s plan, given what the user can put in a month.
class PlanFixes extends ConsumerWidget {
  const PlanFixes({
    super.key,
    required this.check,
    required this.affordable,
    required this.onPicked,
  });

  final GoalCheck check;
  final Money affordable;
  final ValueChanged<GoalPlan> onPicked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fixes = check.fixes(affordable);
    if (fixes == null) return const SizedBox.shrink();
    final say = GoalText(context, ref);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        if (fixes.date case final date?)
          PlanFixRow(
            key: const Key('fixDate'),
            icon: Icons.calendar_today_outlined,
            title: context.tr('goalMoveDate', args: [say.day(date)]),
            subtitle: ref.digits(
              context.plural(
                'goalMoveDateSub',
                fixes.months,
                namedArgs: {'amount': say.money(affordable)},
              ),
            ),
            onTap: () => onPicked((date: date, affordable: affordable)),
          ),
        PlanFixRow(
          key: const Key('fixAmount'),
          icon: Icons.vertical_align_bottom,
          title: context.tr('goalPutMonthly', args: [say.money(fixes.monthly)]),
          subtitle: context.tr('goalKeepsDate', args: [say.day(check.date)]),
          onTap: () => onPicked((date: check.date, affordable: fixes.monthly)),
        ),
      ],
    );
  }
}

/// On a Transfer or an Exchange: what it does to the Goal it moves [change]
/// into (below zero: out of).
class GoalMoveNote extends ConsumerWidget {
  const GoalMoveNote({
    super.key,
    required this.progress,
    required this.change,
    required this.paid,
  });

  final GoalProgress progress;
  final Money change;
  final CalendarDay paid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final after = progress.after(change, paid);
    final status = after.status, all = after.saved, missing = after.short;
    if (status == null || all == null || missing == null) {
      return const SizedBox.shrink();
    }
    final week = after.goal.every == GoalEvery.week;
    final late = after.check?.isLate ?? false;
    final arrived = after.check?.arrived ?? after.periods.first.arrived!;
    final say = GoalText(context, ref);
    final about = after.converted;
    final name = isolate(progress.goal.name);
    final saved = say.money(all, about: about);
    final short = say.money(missing, about: about);
    final behind = status == GoalStatus.behind;
    final text = change.minorUnits < 0
        ? !behind
              ? context.tr('goalDown', args: [name, saved])
              : context.tr(
                  late
                      ? 'goalDownLeft'
                      : week
                      ? 'goalDownShortWeek'
                      : 'goalDownShort',
                  args: [name, saved, short],
                )
        : switch (status) {
            GoalStatus.reached => context.tr(
              'goalWillReach',
              args: [name, saved, say.number(after.goal.target)],
            ),
            GoalStatus.onTrack => context.tr(
              week ? 'goalWillTrackWeek' : 'goalWillTrack',
              args: [
                name,
                say.money(arrived, about: about),
                say.number(after.check?.needed ?? after.goal.target),
              ],
            ),
            GoalStatus.behind => context.tr(
              late
                  ? 'goalStillLeft'
                  : week
                  ? 'goalStillShortWeek'
                  : 'goalStillShort',
              args: [name, short],
            ),
          };
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: InfoBanner(
        icon: behind ? Icons.schedule : accountIcon(AccountType.goalAccount),
        iconColour: behind ? Theme.of(context).colorScheme.error : null,
        text: text,
      ),
    );
  }
}

/// Opens Goal [id]'s screen.
Future<void> openGoal(BuildContext context, String id) =>
    Navigator.of(context)
        .push(MotionPageRoute<void>(builder: (_) => GoalScreen(goalId: id)));
