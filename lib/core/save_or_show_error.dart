import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

import '../data/entries_repository.dart';
import '../data/rate_source.dart';
import '../data/trips_repository.dart';
import 'backup_crypto.dart';
import 'widgets/snackbars.dart';

/// Runs [save]. If it fails, logs why and tells the user, in their language,
/// that it couldn't be saved. Returns whether it worked.
Future<bool> saveOrShowError(
  BuildContext context,
  Future<void> Function() save,
) async {
  try {
    await save();
    return true;
  } catch (error) {
    debugPrint('Save failed: $error');
    if (context.mounted) {
      showInfoSnackbar(ScaffoldMessenger.of(context), saveErrorText(error));
    }
    return false;
  }
}

/// Why a save failed, in the user's language. It needs no context, so it
/// works after the screen that asked has closed.
String saveErrorText(Object error) => switch (error) {
  // Say what is missing when a rate is: the user can type one.
  RateUnavailableException(:final from?, :final to?) => tr(
    'rateUnavailable',
    args: [from, to],
  ),
  RestoreBlockedException(:final reason) => tr(switch (reason) {
    RestoreBlock.accountDeleted => 'restoreBlocked',
    RestoreBlock.alreadyPaid => 'restoreAlreadyPaid',
    RestoreBlock.periodTaken => 'restorePeriodTaken',
  }),
  TripOverlapException(:final other) => tr(
    'tripOverlapSaved',
    args: [other.name],
  ),
  ConfirmBlockedException() => tr('confirmBlocked'),
  BackupException(:final problem) => tr(switch (problem) {
    BackupProblem.notABackup => 'notABackup',
    BackupProblem.tooNew => 'backupTooNew',
    BackupProblem.wrongSecret => 'didNotOpen',
    BackupProblem.damaged => 'backupDamaged',
  }),
  _ => tr('saveFailed'),
};
