import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/motion/motion.dart';
import '../../core/motion/page_route.dart';
import '../../core/save_or_show_error.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/tag_chip.dart';
import '../../core/widgets/widgets.dart';
import '../../data/database.dart';
import '../../data/providers.dart';
import '../../data/tags_repository.dart';
import '../entries/category_display.dart';
import '../entries/entries_providers.dart';
import 'edit_tag_screen.dart';
import 'manage_providers.dart';
import 'manage_rows.dart';

/// Every Tag as a coloured chip with its Entry count, in the user's order,
/// with a Merge banner when two share a name (ADR 0018).
// shortcut: reached from Home's overflow menu; moves into Settings → Manage
// with #39.
class ManageTagsScreen extends ConsumerStatefulWidget {
  const ManageTagsScreen({super.key});

  @override
  ConsumerState<ManageTagsScreen> createState() => _ManageTagsScreenState();
}

class _ManageTagsScreenState extends ConsumerState<ManageTagsScreen> {
  final _dropped = DroppedOrder();

  @override
  Widget build(BuildContext context) {
    final saved = ref.watch(tagsProvider).value ?? [];
    final tags = _dropped.apply(saved, (t) => t.id);
    final counts = ref.watch(tagEntryCountsProvider).value ?? {};
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall!.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final duplicates = duplicateTags(saved);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('tags'))),
      body: Column(
        children: [
          Expanded(
            child: ReorderableListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              buildDefaultDragHandles: false,
              proxyDecorator: (child, index, animation) =>
                  liftRow(context, child, index, animation),
              header: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (duplicates.isNotEmpty)
                    _MergeBanner(
                      group: duplicates.first,
                      onMerge: () => saveOrShowError(context, () async {
                        final repo = ref.read(tagsRepositoryProvider);
                        // The first, in the user's order, is the one that stays.
                        for (final t in duplicates.first.skip(1)) {
                          await repo.merge(
                            keep: duplicates.first.first.id,
                            remove: t.id,
                          );
                        }
                      }),
                    ),
                  SectionCaption(context.tr('yourTags')),
                ],
              ),
              footer: Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
                child: Text(context.tr('tagsHint'), style: muted),
              ),
              itemCount: tags.length,
              onReorderItem: (from, to) async {
                final ids = [for (final t in reordered(tags, from, to)) t.id];
                setState(
                  () => _dropped.drop(ids, [for (final t in saved) t.id]),
                );
                final ok = await saveOrShowError(
                  context,
                  () => ref.read(tagsRepositoryProvider).reorder(ids),
                );
                if (!ok && mounted) setState(_dropped.clear);
              },
              itemBuilder: (context, i) {
                final t = tags[i];
                return ManageRow(
                  key: ValueKey(t.id),
                  index: i,
                  count: tags.length,
                  onTap: () => Navigator.of(context).push(
                    MotionPageRoute<void>(
                      builder: (_) => EditTagScreen(tag: t),
                    ),
                  ),
                  leading: const SizedBox.shrink(),
                  body: Row(
                    children: [
                      Flexible(
                        child: TagChip(name: t.name, colour: t.colourValue),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        entryCountText(context, ref, counts[t.id] ?? 0),
                        style: muted.copyWith(fontSize: 13),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
              child: PillButton(
                key: const Key('addTag'),
                icon: Icons.add,
                label: context.tr('addTag'),
                onPressed: () => Navigator.of(context).push(
                  MotionPageRoute<void>(builder: (_) => const EditTagScreen()),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MergeBanner extends StatelessWidget {
  const _MergeBanner({required this.group, required this.onMerge});

  final List<Tag> group;
  final VoidCallback onMerge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Icon(Icons.merge_type, color: theme.colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('mergeTitle', args: [group.first.name.trim()]),
                  style: theme.textTheme.bodyMedium!.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  context.tr('mergeBody'),
                  style: theme.textTheme.bodySmall!.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          PillButton(
            key: const Key('mergeTags'),
            kind: PillKind.outlined,
            compact: true,
            label: context.tr('merge'),
            onPressed: onMerge,
          ),
        ],
      ),
    );
  }
}
