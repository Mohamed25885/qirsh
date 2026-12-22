import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/save_or_show_error.dart';
import '../../core/widgets/conflict_pair.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/rows.dart';
import '../../core/widgets/widgets.dart';
import '../../data/merge_repository.dart';
import '../../data/providers.dart';
import 'backup_providers.dart';
import 'conflict_text.dart';

/// The Conflicts a Merge Import left for the user (canvas Conflicts): one
/// open with both versions side by side, the rest under it.
class ConflictsScreen extends ConsumerStatefulWidget {
  const ConflictsScreen({super.key});

  @override
  ConsumerState<ConflictsScreen> createState() => _ConflictsScreenState();
}

class _ConflictsScreenState extends ConsumerState<ConflictsScreen> {
  /// The Conflict that is open; the first until one is tapped.
  String? _open;
  bool _busy = false;

  Future<void> _pick(RecordConflict c, {required bool useOther}) async {
    if (_busy) return;
    setState(() => _busy = true);
    await saveOrShowError(
      context,
      () => ref
          .read(mergeRepositoryProvider)
          .resolve(c.here.id, useOther: useOther),
    );
    if (mounted) {
      setState(() {
        _busy = false;
        _open = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium!.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final all = ref.watch(conflictsProvider).value ?? const [];
    final names = ref.watch(conflictNamesProvider).value;
    final open =
        all.where((c) => c.here.id == _open).firstOrNull ?? all.firstOrNull;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.tr('conflicts')),
            Text(
              ref.digits(context.plural('conflictsToReview', all.length)),
              style: theme.textTheme.bodySmall!.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
      body: names == null
          ? const SizedBox.shrink()
          : open == null
          ? Center(child: Text(context.tr('noConflicts'), style: muted))
          : _body(
              ConflictText(
                context,
                ref,
                accounts: names.accounts,
                categories: names.categories,
                tags: names.tags,
              ),
              open,
              [
                for (final c in all)
                  if (c.here.id != open.here.id) c,
              ],
              muted,
            ),
    );
  }

  Widget _body(
    ConflictText text,
    RecordConflict open,
    List<RecordConflict> rest,
    TextStyle muted,
  ) {
    final theme = Theme.of(context);
    final (:here, :there) = text.lines(open);
    final look = text.look(open.here) ?? text.look(open.there);
    final otherIsNewer = open.there.hlc.compareTo(open.here.hlc) > 0;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        Text(context.tr('conflictsIntro'), style: muted),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor:
                        look?.colour.withValues(alpha: 0.18) ??
                        theme.colorScheme.surfaceContainerHigh,
                    foregroundColor: look?.colour ?? theme.colorScheme.primary,
                    child: Icon(look?.icon ?? text.icon(open.there), size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          text.title(open),
                          style: theme.textTheme.titleMedium,
                        ),
                        Text(text.summary(open), style: muted),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ConflictPair(
                thisPhone: ConflictSide(
                  label: context.tr('thisPhone'),
                  lines: here,
                  flagged: true,
                  highlighted: !otherIsNewer,
                ),
                backup: ConflictSide(
                  label: context.tr('backupSide'),
                  lines: there,
                  highlighted: otherIsNewer,
                ),
                note: context.tr('wholeRecordNote'),
              ),
              const SizedBox(height: 14),
              Row(
                spacing: 8,
                children: [
                  // The newer one is filled, as Newer wins would pick.
                  for (final useOther in [false, true])
                    Expanded(
                      child: PillButton(
                        key: Key(useOther ? 'useBackups' : 'keepMine'),
                        label: context.tr(useOther ? 'useBackups' : 'keepMine'),
                        kind: useOther == otherIsNewer
                            ? PillKind.primary
                            : PillKind.outlined,
                        onPressed: _busy
                            ? null
                            : () => _pick(open, useOther: useOther),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        if (rest.isNotEmpty) ...[
          const SizedBox(height: 16),
          SectionCaption(context.tr('stillToReview')),
          InsetGroupedRows(
            children: [
              for (final c in rest)
                NavRow(
                  key: Key('conflict.${c.here.id}'),
                  icon:
                      (text.look(c.here) ?? text.look(c.there))?.icon ??
                      text.icon(c.there),
                  title: text.title(c),
                  subtitle: text.summary(c),
                  onTap: () => setState(() => _open = c.here.id),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
