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

/// "2,418 records".
String recordCount(BuildContext context, WidgetRef ref, int records) =>
    ref.digits(
      context.plural(
        'recordCount',
        records,
        format: NumberFormat('#,##0', 'en'),
      ),
    );

/// Asks for the Backup's Passphrase or Recovery Code and runs [import] with
/// it. With [replace] it first warns that this phone is wiped (canvas
/// ReplaceImport); without, it is a Merge Import. A wrong secret turns it into
/// "That didn't open it" (canvas PassphraseWrong). Returns true once done.
Future<bool> showImportSheet(
  BuildContext context, {
  required bool replace,
  required BackupHeader header,
  required int recordsHere,
  required Future<void> Function(BackupSecret) import,
}) async =>
    await showQirshSheet<bool>(
      context,
      builder: (_) => _Import(
        replace: replace,
        header: header,
        recordsHere: recordsHere,
        import: import,
      ),
    ) ??
    false;

class _Import extends ConsumerStatefulWidget {
  const _Import({
    required this.replace,
    required this.header,
    required this.recordsHere,
    required this.import,
  });

  final bool replace;
  final BackupHeader header;
  final int recordsHere;
  final Future<void> Function(BackupSecret) import;

  @override
  ConsumerState<_Import> createState() => _ImportState();
}

class _ImportState extends ConsumerState<_Import> {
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

  Future<void> _import() async {
    if (_busy || _secret.text.isEmpty) return;
    setState(() => _busy = true);
    var wrong = false;
    final done = await saveOrShowError(context, () async {
      try {
        await widget.import(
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
    final warns = widget.replace || _wrong;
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
                  color: warns
                      ? theme.colorScheme.errorContainer.withAlpha(0x2E)
                      : theme.colorScheme.surfaceContainerHigh,
                ),
                child: Icon(
                  _wrong
                      ? Icons.key_off_outlined
                      : widget.replace
                      ? Icons.warning_amber_rounded
                      : Icons.merge_type,
                  color: warns
                      ? theme.colorScheme.errorContainer
                      : theme.colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              context.tr(
                _wrong
                    ? 'didNotOpen'
                    : widget.replace
                    ? 'replaceTitle'
                    : 'mergeImportTitle',
              ),
              style: theme.textTheme.titleLarge!.copyWith(fontSize: 20),
            ),
            const SizedBox(height: 8),
            Text(
              context.tr(
                !_wrong
                    ? (widget.replace ? 'replaceBody' : 'mergeImportBody')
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
            if (!_wrong && widget.replace) ...[
              const SizedBox(height: 10),
              Text(context.tr('keepBothHint'), style: muted),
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
                // Wiping always takes the button.
                onSubmitted: _wrong || !widget.replace ? _import : null,
              ),
            ),
            if (!_wrong)
              Align(alignment: AlignmentDirectional.centerStart, child: other),
            const SizedBox(height: 14),
            PillButton(
              label: context.tr(
                _busy
                    ? (widget.replace ? 'restoring' : 'working')
                    : _wrong
                    ? 'tryAgain'
                    : widget.replace
                    ? 'wipeAndRestore'
                    : 'merge',
              ),
              kind: !_wrong && widget.replace
                  ? PillKind.destructive
                  : PillKind.primary,
              onPressed: _busy || _secret.text.isEmpty ? null : _import,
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
