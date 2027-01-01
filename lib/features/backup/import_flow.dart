import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart' show Uint8List;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/backup_crypto.dart';
import '../../core/digits.dart';
import '../../core/format_day.dart';
import '../../core/motion/page_route.dart';
import '../../core/save_or_show_error.dart';
import '../../core/widgets/snackbars.dart';
import '../../data/merge_repository.dart';
import 'backup_providers.dart';
import 'conflicts_screen.dart';
import 'import_sheet.dart';
import 'opened_backup_sheet.dart';

/// "2,418 records".
String recordCount(BuildContext context, WidgetRef ref, int records) =>
    ref.digits(
      context.plural(
        'recordCount',
        records,
        format: NumberFormat('#,##0', 'en'),
      ),
    );

/// The day a Backup was made, the year always shown: "Sun, Dec 6, 2026".
String backupDay(BuildContext context, WidgetRef ref, DateTime made) =>
    formatDay(
      made.toLocal(),
      Localizations.localeOf(context).toString(),
      year: true,
      arabicIndicDigits: ref.arabicIndic,
    );

/// Whether the Security screen is importing: one at a time.
final importingProvider = NotifierProvider<Importing, bool>(Importing.new);

class Importing extends Notifier<bool> {
  @override
  bool build() => false;

  Future<void> during(Future<void> Function() import) async {
    state = true;
    try {
      await import();
    } finally {
      state = false;
    }
  }
}

/// Imports [file]: asks for its Passphrase or Recovery Code, warns first when
/// it would [replace], and says what came of it. Throws a [BackupException]
/// for a file that isn't a Backup this app can read.
Future<void> importBackup(
  BuildContext context,
  WidgetRef ref,
  Uint8List file, {
  required bool replace,
}) async {
  final repo = ref.read(backupRepositoryProvider);
  final header = repo.readHeader(file);
  final here = await repo.countRecords();
  if (!context.mounted) return;
  final backup = ref.read(backupProvider.notifier);
  MergeResult? merged;
  final done = await showImportSheet(
    context,
    replace: replace,
    header: header,
    recordsHere: here,
    import: (secret) async => replace
        ? await backup.replaceWith(file, secret)
        : merged = await backup.mergeWith(file, secret),
  );
  if (!done || !context.mounted) return;
  final result = merged;
  showInfoSnackbar(
    ScaffoldMessenger.of(context),
    result == null
        ? context.tr('backupRestored')
        : result.changed == 0
        ? context.tr('mergedNothing')
        : ref.digits(context.plural('mergedCount', result.changed)),
  );
  if (result != null && result.conflicts > 0) {
    // Not waited for: the import is over.
    unawaited(
      Navigator.of(context)
          .push<void>(MotionPageRoute(builder: (_) => const ConflictsScreen())),
    );
  }
}

/// Imports a [file] opened from another app: asks how, then [importBackup].
/// Null is a file that couldn't be read or is too large for a Backup, or a
/// shared photo that couldn't be read. Says so when it isn't a Backup.
Future<void> importOpenedFile(
  BuildContext context,
  WidgetRef ref,
  Uint8List? file,
) => saveOrShowError(context, () async {
  if (file == null) {
    return showInfoSnackbar(
      ScaffoldMessenger.of(context),
      context.tr('fileUnreadable'),
    );
  }
  final header = ref.read(backupRepositoryProvider).readHeader(file);
  final replace = await showOpenedBackupSheet(context, header);
  if (replace == null || !context.mounted) return;
  await importBackup(context, ref, file, replace: replace);
});
