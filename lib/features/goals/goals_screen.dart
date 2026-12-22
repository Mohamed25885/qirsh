import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/motion/page_route.dart';
import '../../core/widgets/account_sheet.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/widgets.dart';
import '../../domain/account.dart';
import '../../domain/goal.dart';
import 'goal_form_screen.dart';
import 'goal_widgets.dart';
import 'goals_providers.dart';
import 'past_goals_screen.dart';

/// Every Goal, grouped by how it stands, the ones behind first.
class GoalsScreen extends ConsumerWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loaded = ref.watch(goalsProvider).hasValue;
    final goals = ref.watch(goalProgressProvider);
    final past = ref.watch(pastGoalsProvider).value ?? const <PastGoal>[];
    final groups = [
      for (final status in [
        GoalStatus.behind,
        GoalStatus.onTrack,
        GoalStatus.reached,
        null,
      ])
        (
          status,
          [
            for (final g in goals)
              if (g.status == status) g,
          ],
        ),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('goals')),
        actions: [
          if (goals.isNotEmpty)
            IconButton(
              key: const Key('addGoal'),
              tooltip: context.tr('newGoal'),
              icon: const Icon(Icons.add),
              onPressed: () => openNewGoal(context),
            ),
        ],
      ),
      body: loaded && goals.isEmpty
          ? _NoGoals(past: past.isNotEmpty)
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              children: [
                for (final (status, own) in groups)
                  if (own.isNotEmpty) ...[
                    SectionCaption(
                      context.tr('goalStatus.${status?.name ?? 'unknown'}'),
                    ),
                    InsetGroupedRows(
                      children: [for (final g in own) GoalCard(g)],
                    ),
                  ],
                if (past.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  const PastGoalsRow(),
                ],
              ],
            ),
    );
  }
}

class _NoGoals extends StatelessWidget {
  const _NoGoals({required this.past});

  final bool past;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      children: [
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(32),
              child: Column(
                children: [
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      color: scheme.secondaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      accountIcon(AccountType.goalAccount),
                      size: 36,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    context.tr('noGoals'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall!.copyWith(
                      fontWeight: FontWeight.w300,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    context.tr('noGoalsBody'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium!.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (past)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: PastGoalsRow(),
          ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: PillButton(
              key: const Key('addGoal'),
              label: context.tr('newGoal'),
              onPressed: () => openNewGoal(context),
            ),
          ),
        ),
      ],
    );
  }
}

/// "All 4": the end of a GOALS caption, opening every Goal. With none left it
/// opens the Past Goals, and without those either it isn't there.
class AllGoalsLink extends ConsumerWidget {
  const AllGoalsLink({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(goalProgressProvider).length;
    if (count == 0 && (ref.watch(pastGoalsProvider).value ?? []).isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: TextButton(
        key: const Key('allGoals'),
        onPressed: () => count == 0
            ? openPastGoals(context)
            : Navigator.of(context).push(
                MotionPageRoute<void>(builder: (_) => const GoalsScreen()),
              ),
        child: Text(
          count == 0
              ? context.tr('pastGoals')
              : context.tr('goalsAll', args: [ref.digits('$count')]),
          style: Theme.of(context).textTheme.bodySmall!.copyWith(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      ),
    );
  }
}

/// Home's GOALS: up to 3, the ones behind first. Nothing without a Goal.
class HomeGoals extends ConsumerWidget {
  const HomeGoals({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goals = ref.watch(goalProgressProvider);
    if (goals.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: SectionCaption(context.tr('goals'))),
            const AllGoalsLink(),
          ],
        ),
        InsetGroupedRows(
          children: [for (final g in goals.take(3)) GoalCard(g)],
        ),
      ],
    );
  }
}

void openNewGoal(BuildContext context) =>
    Navigator.of(context)
        .push(MotionPageRoute<void>(builder: (_) => const GoalFormScreen()));
