import 'dart:typed_data';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/backup_crypto.dart';
import '../../core/digits.dart';
import '../../core/format_day.dart';
import '../../core/save_or_show_error.dart';
import '../../core/widgets/captioned_field.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/qirsh_sheet.dart';
import '../../core/widgets/secret_field.dart';
import 'backup_providers.dart';

/// "2,418 records".
String recordCount(BuildContext context, WidgetRef ref, int records) =>
    ref.digits(
      context.plural(
        'recordCount',
        records,
        format: NumberFormat('#,##0', 'en'),
      ),
    );

/// Warns before Replace Import wipes this phone, and asks for the Backup's
/// Passphrase or Recovery Code (canvas ReplaceImport). A wrong one turns it
/// into "That didn't open it" (canvas PassphraseWrong). Returns true once
/// restored.
Future<bool> showReplaceImportSheet(
  BuildContext context, {
  required Uint8List file,
  required BackupHeader header,
  required int recordsHere,
}) async =>
    await showQirshSheet<bool>(
      context,
      builder: (_) =>
          _ReplaceImport(file: file, header: header, recordsHere: recordsHere),
    ) ??
    false;

class _ReplaceImport extends ConsumerStatefulWidget {
  const _ReplaceImport({
    required this.file,
    required this.header,
    required this.recordsHere,
  });

  final Uint8List file;
  final BackupHeader header;
  final int recordsHere;

  @override
  ConsumerState<_ReplaceImport> createState() => _ReplaceImportState();
}

class _ReplaceImportState extends ConsumerState<_ReplaceImport> {
  final _secret = TextEditingController();
  bool _byCode = false;
  bool _busy = false;

  /// What was typed last didn't open it.
  bool _wrong = false;

  @override
  void initState() {
    super.initState();
    _secret.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _secret.dispose();
    super.dispose();
  }

  Future<void> _restore() async {
    if (_busy || _secret.text.isEmpty) return;
    setState(() => _busy = true);
    var wrong = false;
    final done = await saveOrShowError(context, () async {
      try {
        await ref
            .read(backupProvider.notifier)
            .replaceWith(
              widget.file,
              _byCode
                  ? RecoveryCodeSecret(_secret.text)
                  : PassphraseSecret(_secret.text),
            );
      } on BackupException catch (e) {
        if (e.problem != BackupProblem.wrongSecret) rethrow;
        wrong = true;
      }
    });
    if (!mounted) return;
    // Anything else that failed was told behind the sheet: close it.
    if (!done) return Navigator.of(context).pop(false);
    if (!wrong) return Navigator.of(context).pop(true);
    setState(() {
      _busy = false;
      _wrong = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium!.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final day = formatDay(
      widget.header.made.toLocal(),
      Localizations.localeOf(context).toString(),
      year: true,
      arabicIndicDigits: ref.arabicIndic,
    );
    Widget count(String label, int n) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Expanded(child: Text(label, style: muted)),
          const SizedBox(width: 12),
          Text(recordCount(context, ref, n), style: theme.textTheme.bodyMedium),
        ],
      ),
    );
    final other = TextButton(
      onPressed: _busy
          ? null
          : () => setState(() {
              _byCode = !_byCode;
              _wrong = false;
              _secret.clear();
            }),
      child: Text(
        context.tr(_byCode ? 'usePassphraseInstead' : 'useCodeInstead'),
      ),
    );
    return PopScope(
      // Not half way: the restore finishes, then the sheet closes itself.
      canPop: !_busy,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: theme.colorScheme.errorContainer.withAlpha(0x2E),
                ),
                child: Icon(
                  _wrong ? Icons.key_off_outlined : Icons.warning_amber_rounded,
                  color: theme.colorScheme.errorContainer,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              context.tr(_wrong ? 'didNotOpen' : 'replaceTitle'),
              style: theme.textTheme.titleLarge!.copyWith(fontSize: 20),
            ),
            const SizedBox(height: 8),
            Text(
              context.tr(
                !_wrong
                    ? 'replaceBody'
                    : _byCode
                    ? 'wrongCodeBody'
                    : 'wrongPassphraseBody',
                args: [day],
              ),
              style: theme.textTheme.bodyMedium,
            ),
            if (!_wrong) ...[
              const SizedBox(height: 14),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    count(context.tr('onThisPhone'), widget.recordsHere),
                    const Divider(height: 1),
                    count(context.tr('inTheBackup'), widget.header.records),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            CaptionedField(
              caption: context.tr(
                _byCode ? 'recoveryCode' : 'backupPassphrase',
              ),
              errorText: _wrong
                  ? context.tr(
                      _byCode ? 'codeCheckHint' : 'passphraseCheckHint',
                    )
                  : null,
              child: SecretField(
                // A new field each way, so a shown Passphrase isn't kept.
                key: ValueKey('backupSecret.$_byCode'),
                controller: _secret,
                hidden: !_byCode,
                enabled: !_busy,
                error: _wrong,
                onSubmitted: _wrong ? _restore : null,
              ),
            ),
            if (!_wrong)
              Align(alignment: AlignmentDirectional.centerStart, child: other),
            const SizedBox(height: 14),
            PillButton(
              label: context.tr(
                _busy
                    ? 'restoring'
                    : _wrong
                    ? 'tryAgain'
                    : 'wipeAndRestore',
              ),
              kind: _wrong ? PillKind.primary : PillKind.destructive,
              onPressed: _busy || _secret.text.isEmpty ? null : _restore,
            ),
            const SizedBox(height: 4),
            if (_wrong)
              other
            else
              PillButton(
                label: context.tr('cancel'),
                kind: PillKind.ghost,
                onPressed: _busy
                    ? null
                    : () => Navigator.of(context).pop(false),
              ),
          ],
        ),
      ),
    );
  }
}
