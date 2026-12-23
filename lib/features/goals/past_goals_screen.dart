import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_money.dart';
import '../../core/motion/page_route.dart';
import '../../core/theme.dart';
import '../../core/widgets/account_sheet.dart';
import '../../core/widgets/rows.dart';
import '../../core/widgets/widgets.dart';
import '../../data/providers.dart';
import '../../domain/goal.dart';
import 'goal_widgets.dart';
import 'goals_providers.dart';

/// The row that opens [PastGoalsScreen], with how many there are.
class PastGoalsRow extends ConsumerWidget {
  const PastGoalsRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => InsetGroupedRows(
    children: [
      NavRow(
        key: const Key('pastGoals'),
        title: context.tr('pastGoals'),
        value: ref.digits('${ref.watch(pastGoalsProvider).value?.length ?? 0}'),
        onTap: () => openPastGoals(context),
      ),
    ],
  );
}

Future<void> openPastGoals(BuildContext context) =>
    Navigator.of(context)
        .push(MotionPageRoute<void>(builder: (_) => const PastGoalsScreen()));

/// The Goals that were used or stopped, the latest first.
class PastGoalsScreen extends ConsumerWidget {
  const PastGoalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final past = ref.watch(pastGoalsProvider).value ?? const <PastGoal>[];
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('pastGoals'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          InsetGroupedRows(children: [for (final g in past) _PastGoalRow(g)]),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
            child: Text(
              context.tr('pastGoalsNote'),
              style: theme.textTheme.bodySmall!.copyWith(
                fontSize: 12,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PastGoalRow extends ConsumerWidget {
  const _PastGoalRow(this.goal);

  final PastGoal goal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final say = GoalText(context, ref);
    final day = say.day(goal.closed);
    final to = (ref.watch(allBalancesProvider).value ?? [])
        .where((b) => b.account.id == goal.toAccountId)
        .firstOrNull
        ?.account;
    final where = goal.amount == null
        ? null
        : goal.toAccountId == null
        ? context.tr('external')
        // An Account since deleted has no name to give.
        : to == null
        ? null
        : isolate(accountPickerName(context, to));
    return Padding(
      key: Key('pastGoal.${goal.id}'),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        spacing: 12,
        children: [
          const GoalTile(muted: true),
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
                      style: theme.textTheme.bodyLarge!.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (goal.amount case final amount?) OneLineMoney(amount),
                  ],
                ),
                const SizedBox(height: 2),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 8,
                  children: [
                    Text(
                      where == null
                          ? day
                          : context.tr('goalMovedTo', args: [where, day]),
                      style: theme.textTheme.bodySmall!.copyWith(
                        fontSize: 13,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      context.tr(
                        goal.reached ? 'goalStatus.reached' : 'goalStopped',
                      ),
                      style: theme.textTheme.bodySmall!.copyWith(
                        fontSize: 13,
                        fontWeight: goal.reached ? FontWeight.w600 : null,
                        color: goal.reached
                            ? goodNewsText(scheme)
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
