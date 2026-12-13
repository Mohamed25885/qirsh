import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/motion/motion.dart';
import '../../core/widgets/confirm_sheet.dart';
import '../../data/database.dart';
import '../entries/category_display.dart';

/// Asks where [category]'s Entries move before it is deleted, in a
/// ConfirmSheet: Other is preselected, the Category Limit goes too, and the
/// button is amber. Returns the id they move to, or null when cancelled
/// (ADR 0018). [others] is every Category that is left, in the user's order;
/// [counts] is how many Entries each has, to suggest the two most used.
Future<String?> showDeleteCategorySheet(
  BuildContext context,
  WidgetRef ref, {
  required Category category,
  required List<Category> others,
  required Map<String, int> counts,
  required int entries,
}) async {
  final name = categoryLabel(context, category);
  final other = others.where((c) => c.builtIn == 'other').firstOrNull;
  final picked = ValueNotifier<String>((other ?? others.first).id);
  // Other, then the two most used (the user's order breaks a tie).
  final used = [...others.where((c) => c != other)]
    ..sort((a, b) => (counts[b.id] ?? 0).compareTo(counts[a.id] ?? 0));
  final suggested = [?other, ...used.take(other == null ? 3 : 2)];
  final ok = await showConfirmSheet(
    context,
    title: context.tr('deleteCategoryTitle', args: [name]),
    message: context.plural(
      'deleteCategoryBody',
      entries,
      namedArgs: {'count': ref.digits('$entries'), 'name': name},
    ),
    confirmLabel: ref.digits(context.plural('deleteAndMove', entries)),
    cancelLabel: context.tr('cancel'),
    icon: category.look.icon,
    iconColour: category.look.colour,
    child: _MoveTo(
      picked: picked,
      others: others,
      suggested: suggested,
      name: name,
      showPicker: entries > 0,
    ),
  );
  final moveTo = picked.value;
  picked.dispose();
  return ok ? moveTo : null;
}

class _MoveTo extends StatelessWidget {
  const _MoveTo({
    required this.picked,
    required this.others,
    required this.suggested,
    required this.name,
    required this.showPicker,
  });

  final ValueNotifier<String> picked;
  final List<Category> others;
  final List<Category> suggested;
  final String name;
  final bool showPicker;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showPicker) ...[
          Text(
            context.tr('moveEntriesTo').toUpperCase(),
            style: theme.textTheme.labelSmall!.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          ValueListenableBuilder(
            valueListenable: picked,
            builder: (context, id, _) {
              // A Category picked with Choose... joins the chips.
              final chips = [
                ...suggested,
                if (!suggested.any((c) => c.id == id))
                  others.firstWhere((c) => c.id == id),
              ];
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final o in chips)
                    FilterChip(
                      key: o.id == id ? const Key('moveTarget') : null,
                      selected: o.id == id,
                      showCheckmark: false,
                      avatar: Icon(o.look.icon, size: 18),
                      label: Text(categoryLabel(context, o)),
                      onSelected: (_) => picked.value = o.id,
                    ),
                  ActionChip(
                    key: const Key('chooseTarget'),
                    label: Text(context.tr('chooseCategory')),
                    onPressed: () async {
                      final c = await showMotionSheet<Category>(
                        context: context,
                        isScrollControlled: true,
                        builder: (_) => SafeArea(
                          child: ListView(
                            shrinkWrap: true,
                            children: [
                              for (final o in others)
                                ListTile(
                                  leading: Icon(
                                    o.look.icon,
                                    color: o.look.colour,
                                  ),
                                  title: Text(categoryLabel(context, o)),
                                  selected: o.id == id,
                                  onTap: () => Navigator.of(context).pop(o),
                                ),
                            ],
                          ),
                        ),
                      );
                      if (c != null) picked.value = c.id;
                    },
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
        ],
        Text(
          context.tr('categoryLimitGoes', args: [name]),
          style: theme.textTheme.bodySmall!.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
