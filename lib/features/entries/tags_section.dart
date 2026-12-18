import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/add_chip.dart';
import '../../core/widgets/tag_chip.dart';
import '../../core/widgets/widgets.dart';
import '../../data/database.dart';
import '../../data/providers.dart';
import 'category_display.dart';
import 'entries_providers.dart';
import 'tag_sheet.dart';

/// The Tags most used with a Category, as ids (up to 4).
final suggestedTagIdsProvider = StreamProvider.family<List<String>, String>(
  (ref, categoryId) =>
      ref.watch(tagsRepositoryProvider).watchTopTagIds(categoryId),
);

/// The TAGS section of Add and Edit Expense: the picked Tags as chips with an
/// x, a dashed "+ Add" chip, an "All Tags" link, and under them a Suggested
/// row of outline chips for the Tags often used with [category].
class TagsSection extends ConsumerWidget {
  const TagsSection({
    super.key,
    required this.selected,
    required this.onChanged,
    this.category,
  });

  final Set<String> selected;
  final ValueChanged<Set<String>> onChanged;

  /// The picked Category; null when there is none to suggest from.
  final Category? category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final all = ref.watch(tagsProvider).value ?? [];
    final byId = {for (final t in all) t.id: t};
    final suggestedIds = category == null
        ? const <String>[]
        : ref.watch(suggestedTagIdsProvider(category!.id)).value ??
              const <String>[];
    final suggested = [
      for (final id in suggestedIds)
        if (byId[id] != null && !selected.contains(id)) byId[id]!,
    ];
    Future<void> open() async {
      final picked = await showTagSheet(context, selected);
      if (picked != null) onChanged(picked);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(child: SectionCaption(context.tr('tags'))),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 4, bottom: 4),
              child: InkWell(
                key: const Key('allTags'),
                onTap: open,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 32),
                  child: Center(
                    child: Text(
                      context.tr('allTagsHeading'),
                      style: theme.textTheme.bodySmall!.copyWith(
                        fontSize: 13,
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final t in all)
              if (selected.contains(t.id))
                TagChip(
                  name: t.name,
                  colour: t.colourValue,
                  removeLabel: context.tr('removeTag', args: [t.name]),
                  onRemove: () => onChanged({...selected}..remove(t.id)),
                ),
            AddChip(
              key: const Key('addTag'),
              label: context.tr('add'),
              onTap: open,
            ),
          ],
        ),
        if (suggested.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
            child: Text(
              context.tr(
                'suggestedTags',
                args: [categoryLabel(context, category!)],
              ),
              style: theme.textTheme.bodySmall!.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in suggested)
                TagChip(
                  name: t.name,
                  colour: t.colourValue,
                  outline: true,
                  onTap: () => onChanged({...selected, t.id}),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
