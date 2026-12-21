import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

import '../data/entries_repository.dart';
import '../data/rate_source.dart';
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
      // Say what is missing when a rate is: the user can type one.
      final text = switch (error) {
        RateUnavailableException(:final from?, :final to?) => context.tr(
          'rateUnavailable',
          args: [from, to],
        ),
        RestoreBlockedException(reason: RestoreBlock.accountDeleted) =>
          context.tr('restoreBlocked'),
        RestoreBlockedException(reason: RestoreBlock.alreadyPaid) => context.tr(
          'restoreAlreadyPaid',
        ),
        ConfirmBlockedException() => context.tr('confirmBlocked'),
        _ => context.tr('saveFailed'),
      };
      showInfoSnackbar(ScaffoldMessenger.of(context), text);
    }
    return false;
  }
}
