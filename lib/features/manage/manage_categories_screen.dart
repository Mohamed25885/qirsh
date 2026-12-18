import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/motion/motion.dart';
import '../../core/motion/page_route.dart';
import '../../core/save_or_show_error.dart';
import '../../core/widgets/pill_button.dart';
import '../../data/database.dart' show Category;
import '../../data/providers.dart';
import '../entries/category_display.dart';
import '../entries/entries_providers.dart';
import 'edit_category_screen.dart';
import 'manage_providers.dart';
import 'manage_rows.dart';

/// Every Category, built-in ones too, in the user's order: drag a handle to
/// reorder the Add Expense grid, tap a row to edit it (ADR 0018).
// shortcut: reached from Home's overflow menu; moves into Settings → Manage
// with #39.
class ManageCategoriesScreen extends ConsumerStatefulWidget {
  const ManageCategoriesScreen({super.key});

  @override
  ConsumerState<ManageCategoriesScreen> createState() =>
      _ManageCategoriesScreenState();
}

class _ManageCategoriesScreenState
    extends ConsumerState<ManageCategoriesScreen> {
  final _dropped = DroppedOrder();

  @override
  Widget build(BuildContext context) {
    final saved = ref.watch(categoriesProvider).value ?? <Category>[];
    final categories = _dropped.apply<Category>(saved, (c) => c.id);
    final counts = ref.watch(categoryEntryCountsProvider).value ?? {};
    final muted = Theme.of(context).textTheme.bodySmall!
        .copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('categories'))),
      body: Column(
        children: [
          Expanded(
            child: ReorderableListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              buildDefaultDragHandles: false,
              proxyDecorator: (child, index, animation) =>
                  liftRow(context, child, index, animation),
              header: Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 4, 12),
                child: Text(
                  context.tr('manageHint'),
                  style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              footer: Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
                child: Text(context.tr('manageIdNote'), style: muted),
              ),
              itemCount: categories.length,
              onReorderItem: (from, to) async {
                final ids = [
                  for (final c in reordered(categories, from, to)) c.id,
                ];
                setState(
                  () => _dropped.drop(ids, [for (final c in saved) c.id]),
                );
                final ok = await saveOrShowError(
                  context,
                  () => ref.read(categoriesRepositoryProvider).reorder(ids),
                );
                if (!ok && mounted) setState(_dropped.clear);
              },
              itemBuilder: (context, i) {
                final c = categories[i];
                final look = c.look;
                final n = counts[c.id] ?? 0;
                return ManageRow(
                  key: ValueKey(c.id),
                  index: i,
                  count: categories.length,
                  onTap: () => Navigator.of(context).push(
                    MotionPageRoute<void>(
                      builder: (_) => EditCategoryScreen(category: c),
                    ),
                  ),
                  leading: Padding(
                    padding: const EdgeInsetsDirectional.only(end: 12),
                    child: CircleAvatar(
                      radius: 20,
                      backgroundColor: look.colour.withValues(alpha: 0.18),
                      foregroundColor: look.colour,
                      child: Icon(look.icon, size: 20),
                    ),
                  ),
                  body: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        categoryLabel(context, c),
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      Text(
                        [
                          if (c.builtIn != null) context.tr('builtIn'),
                          entryCountText(context, ref, n),
                        ].join(' · '),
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
                key: const Key('addCategory'),
                icon: Icons.add,
                label: context.tr('addCategory'),
                onPressed: () => Navigator.of(context).push(
                  MotionPageRoute<void>(
                    builder: (_) => const EditCategoryScreen(),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
