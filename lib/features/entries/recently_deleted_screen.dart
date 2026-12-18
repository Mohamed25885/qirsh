import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/save_or_show_error.dart';
import '../../data/providers.dart';
import '../../domain/entry_item.dart';
import '../../domain/restore_window.dart';
import 'entries_feed.dart';
import 'entries_providers.dart';

/// Entries deleted in the last 30 days, each with the days left and Restore
/// (ADR 0019).
class RecentlyDeletedScreen extends ConsumerWidget {
  const RecentlyDeletedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(deletedEntriesProvider).value ?? [];
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('recentlyDeleted'))),
      body: CustomScrollView(
        slivers: [
          SliverEntriesFeed(
            items: items,
            action: (e) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  // Muted, on the leading side; it wraps rather than being cut.
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(start: 4),
                      child: Text(
                        ref.digits(
                          context.plural('deletedForGood', _daysLeft(ref, e)),
                        ),
                        style: Theme.of(context).textTheme.bodySmall!.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.restore),
                    label: Text(context.tr('restore')),
                    onPressed: () => saveOrShowError(
                      context,
                      () => ref.read(entriesRepositoryProvider).restore(e.id),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (items.isEmpty)
            SliverToBoxAdapter(child: emptyNote(context, 'noDeleted')),
        ],
      ),
    );
  }
}

int _daysLeft(WidgetRef ref, EntryItem e) => daysLeftToRestore(
  e.deletedAt ?? ref.read(clockProvider)(),
  ref.read(clockProvider)(),
);
