import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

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
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.tr('saveFailed'))));
    }
    return false;
  }
}
