import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/segmented_control.dart';
import '../../core/widgets/widgets.dart';
import '../../domain/merge.dart';
import 'backup_providers.dart';

/// "Newer wins / Ask me", with what the picked one does: what a Merge Import
/// does with a record changed on both sides (ADR 0044).
class ConflictPolicyControl extends ConsumerWidget {
  const ConflictPolicyControl({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final policy =
        ref.watch(conflictPolicyProvider).value ?? ConflictPolicy.newerWins;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionCaption(context.tr('conflictPolicy')),
        SegmentedControl<ConflictPolicy>(
          options: [
            SegmentedOption(ConflictPolicy.newerWins, context.tr('newerWins')),
            SegmentedOption(ConflictPolicy.askMe, context.tr('askMe')),
          ],
          selected: policy,
          onChanged: ref.read(conflictPolicyProvider.notifier).set,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
          child: Text(
            context.tr(
              policy == ConflictPolicy.newerWins
                  ? 'newerWinsHint'
                  : 'askMeHint',
            ),
            style: theme.textTheme.bodySmall!.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
