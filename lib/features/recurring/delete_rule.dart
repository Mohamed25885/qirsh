import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/save_or_show_error.dart';
import '../../core/widgets/dialogs.dart';
import '../../data/providers.dart';
import '../../domain/recurring_rule.dart';

/// Asks, then stops [rule]: the list's swipe and the edit form's bin both
/// use it. True when it was deleted.
Future<bool> deleteRule(
  BuildContext context,
  WidgetRef ref,
  RecurringRule rule,
) async {
  final sure = await showConfirmDialog(
    context,
    title: context.tr('deleteRule'),
    message: context.tr('deleteRuleBody'),
  );
  if (!sure || !context.mounted) return false;
  return saveOrShowError(
    context,
    () => ref.read(recurringRepositoryProvider).delete(rule.id),
  );
}
