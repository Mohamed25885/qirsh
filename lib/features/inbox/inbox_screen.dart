import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/save_or_show_error.dart';
import '../../core/widgets/widgets.dart';
import '../../data/providers.dart';
import '../../domain/entry_item.dart';
import '../entries/edit_entry_screen.dart';
import '../entries/entries_feed.dart';
import '../entries/category_display.dart';
import '../entries/entries_providers.dart';
import 'import_listener.dart';
import 'inbox_providers.dart';

/// Pending Entries waiting for the user (ADR 0022): each shows the amount it
/// would be, marked projected, and can be confirmed, edited (tap) or
/// discarded. Paste adds one from the clipboard. Nothing here confirms or
/// expires by itself.
class InboxScreen extends ConsumerWidget {
  const InboxScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(pendingEntriesProvider).value ?? [];
    final home = ref.watch(settingsProvider).value?.defaultCurrency;
    final muted = TextStyle(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('inbox')),
        actions: [
          IconButton(
            key: const Key('pasteIntoInbox'),
            tooltip: context.tr('paste'),
            icon: const Icon(Icons.content_paste),
            onPressed: () async {
              final clip = await Clipboard.getData(Clipboard.kTextPlain);
              if (!context.mounted) return;
              final result = await ref
                  .read(textImporterProvider)
                  .importText(clip?.text ?? '');
              if (context.mounted) showImportResult(context, result);
            },
          ),
        ],
      ),
      body: items.isEmpty || home == null
          ? emptyNote(context, 'inboxEmpty')
          : ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Text(context.tr('inboxNote'), style: muted),
                ),
                for (final e in items) ...[
                  InkWell(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => EditEntryScreen(entry: e),
                      ),
                    ),
                    child: _PendingRow(e, home),
                  ),
                  _Actions(e),
                ],
              ],
            ),
    );
  }
}

class _PendingRow extends ConsumerWidget {
  const _PendingRow(this.entry, this.home);

  final EntryItem entry;
  final String home;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shown = entry.shownIn(home);
    final category = categoryById(
      ref.watch(categoriesProvider).value ?? [],
      entry.categoryId,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EntryRow(
          category: category?.builtIn,
          title: entryTitle(context, entry, ref),
          amount: shown.amount,
          original: shown.original,
        ),
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 76, end: 20),
          child: Text(
            context.tr('projected'),
            style: Theme.of(context).textTheme.bodySmall!.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

class _Actions extends ConsumerWidget {
  const _Actions(this.entry);

  final EntryItem entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    child: Wrap(
      alignment: WrapAlignment.end,
      children: [
        TextButton(
          key: const Key('discardPending'),
          onPressed: () => saveOrShowError(
            context,
            () => ref.read(entriesRepositoryProvider).discard(entry.id),
          ),
          child: Text(context.tr('discard')),
        ),
        FilledButton.tonal(
          key: const Key('confirmPending'),
          onPressed: () => saveOrShowError(
            context,
            () => ref.read(entriesRepositoryProvider).confirm(entry.id),
          ),
          child: Text(context.tr('confirm')),
        ),
      ],
    ),
  );
}
