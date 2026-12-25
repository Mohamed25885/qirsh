import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/backup_crypto.dart';
import '../../core/digits.dart';
import '../../core/widgets/captioned_field.dart';
import '../../core/widgets/info_banner.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/secret_field.dart';
import 'sync_widgets.dart';

/// Asks for the other phone's Passphrase or Recovery Code (canvas SyncSecret,
/// SyncSecretCode, SyncSecretWrong). It stays while one is checked.
class SyncSecretView extends ConsumerStatefulWidget {
  const SyncSecretView({
    super.key,
    required this.triesLeft,
    required this.onSecret,
    required this.onClose,
  });

  /// Null before the first try.
  final int? triesLeft;

  /// Null while the last one is checked.
  final ValueChanged<BackupSecret>? onSecret;
  final VoidCallback onClose;

  @override
  ConsumerState<SyncSecretView> createState() => _SyncSecretViewState();
}

class _SyncSecretViewState extends ConsumerState<SyncSecretView> {
  final _secret = TextEditingController();
  bool _byCode = false;

  /// What was typed last didn't open it.
  bool _wrong = false;

  @override
  void initState() {
    super.initState();
    _secret.addListener(() => setState(() {}));
  }

  @override
  void didUpdateWidget(SyncSecretView old) {
    super.didUpdateWidget(old);
    if (widget.triesLeft != old.triesLeft) _wrong = true;
  }

  @override
  void dispose() {
    _secret.dispose();
    super.dispose();
  }

  void _submit() {
    if (_secret.text.isEmpty) return;
    widget.onSecret?.call(
      _byCode
          ? RecoveryCodeSecret(_secret.text)
          : PassphraseSecret(_secret.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    final busy = widget.onSecret == null;
    final wrong = _wrong && !busy;
    return SyncPage(
      onClose: widget.onClose,
      actions: [
        PillButton(
          label: context.tr(busy ? 'working' : 'continue'),
          onPressed: busy || _secret.text.isEmpty ? null : _submit,
        ),
        PillButton(
          kind: PillKind.ghost,
          label: context.tr(
            _byCode ? 'usePassphraseInstead' : 'useCodeInstead',
          ),
          onPressed: busy
              ? null
              : () => setState(() {
                  _byCode = !_byCode;
                  _wrong = false;
                  _secret.clear();
                }),
        ),
      ],
      children: [
        SyncQuestion(
          title: context.tr(_byCode ? 'syncSecretCode' : 'syncSecret'),
          body: context.tr('syncSecretBody'),
        ),
        CaptionedField(
          caption: context.tr(
            _byCode ? 'syncOtherCode' : 'syncOtherPassphrase',
          ),
          errorText: wrong
              ? '${context.tr(_byCode ? 'codeCheckHint' : 'syncWrongPassphrase')}'
                    '${_byCode ? '. ' : ' '}'
                    '${ref.digits(context.plural('syncTriesLeft', widget.triesLeft!))}'
              : null,
          child: SecretField(
            // A new field each way, so a shown Passphrase isn't kept.
            key: ValueKey('syncSecret.$_byCode'),
            controller: _secret,
            hidden: !_byCode,
            enabled: !busy,
            error: wrong,
            onSubmitted: _submit,
          ),
        ),
        const SizedBox(height: 20),
        InfoBanner(
          icon: Icons.shield_outlined,
          text: context.tr('syncSecretKeeps'),
        ),
      ],
    );
  }
}
