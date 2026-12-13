import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:easy_localization/easy_localization.dart';

import '../../core/motion/motion.dart';
import '../../core/save_or_show_error.dart';
import '../../core/widgets/snackbars.dart';
import '../../data/entries_repository.dart';
import '../../data/providers.dart';

/// Offers Undo for the Entry [id] that was just deleted (ADR 0019). The words
/// come in, so this can run after the screen that asked has closed.
void showEntryDeleted(
  ScaffoldMessengerState messenger,
  EntriesRepository repo,
  String id, {
  required String done,
  required String undo,
  required String blocked,
}) => showUndoSnackbar(
  messenger,
  message: done,
  undoLabel: undo,
  onUndo: () => repo.restore(id).catchError((Object _) {
    showInfoSnackbar(messenger, blocked);
    return false;
  }),
);

/// Deletes the Entry [id] at once (no question), waits for its row to slide
/// out and its space to close, then offers Undo.
Future<void> deleteEntryWithUndo(
  BuildContext context,
  WidgetRef ref,
  String id,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final repo = ref.read(entriesRepositoryProvider);
  final done = context.tr('entryDeleted');
  final undo = context.tr('undo');
  final blocked = context.tr('restoreBlocked');
  final wait = Motion.duration(context, Motion.medium);
  if (!await saveOrShowError(context, () => repo.delete(id))) return;
  if (wait > Duration.zero) await Future<void>.delayed(wait);
  if (!messenger.mounted) return;
  showEntryDeleted(
    messenger,
    repo,
    id,
    done: done,
    undo: undo,
    blocked: blocked,
  );
}
