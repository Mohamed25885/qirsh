import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/backup_crypto.dart';
import '../../core/motion/motion.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/qirsh_sheet.dart';
import '../../core/widgets/radio_option.dart';
import 'conflict_policy_control.dart';
import 'import_flow.dart';

/// Asks how to import a Backup opened from another app. Returns whether to
/// replace, or null when cancelled.
Future<bool?> showOpenedBackupSheet(
  BuildContext context,
  BackupHeader header,
) => showQirshSheet<bool>(
  context,
  builder: (_) => OpenedBackupSheet(header: header),
);

class OpenedBackupSheet extends ConsumerStatefulWidget {
  const OpenedBackupSheet({super.key, required this.header});

  final BackupHeader header;

  @override
  ConsumerState<OpenedBackupSheet> createState() => _OpenedBackupSheetState();
}

class _OpenedBackupSheetState extends ConsumerState<OpenedBackupSheet> {
  bool _replace = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget option(bool replace, String name) => RadioOption(
      key: Key(name),
      title: context.tr(name),
      subtitle: context.tr('${name}Hint'),
      selected: _replace == replace,
      onTap: () => setState(() => _replace = replace),
    );
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.tr('openedBackupTitle'),
            style: theme.textTheme.titleLarge!.copyWith(fontSize: 20),
          ),
          const SizedBox(height: 4),
          Text(
            '${backupDay(context, ref, widget.header.made)} · '
            '${recordCount(context, ref, widget.header.records)}',
            style: theme.textTheme.bodyMedium!.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          option(false, 'mergeImport'),
          const SizedBox(height: 10),
          option(true, 'replaceImport'),
          Fold(
            show: !_replace,
            child: const Padding(
              padding: EdgeInsets.only(top: 16),
              child: ConflictPolicyControl(),
            ),
          ),
          const SizedBox(height: 18),
          PillButton(
            label: context.tr('continue'),
            onPressed: () => Navigator.of(context).pop(_replace),
          ),
          const SizedBox(height: 4),
          PillButton(
            label: context.tr('cancel'),
            kind: PillKind.ghost,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}
