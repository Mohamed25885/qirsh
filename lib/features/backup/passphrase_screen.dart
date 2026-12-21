import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/backup_crypto.dart';
import '../../core/save_or_show_error.dart';
import '../../core/widgets/captioned_field.dart';
import '../../core/widgets/info_banner.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/strength_meter.dart';
import '../../domain/passphrase_strength.dart';
import 'backup_providers.dart';

/// Chooses the Passphrase (canvas PassphraseSet), or changes it (canvas
/// PassphraseChange) when [current] is set. Setting pops the new keys, which
/// nothing keeps yet; changing saves them and pops true.
class PassphraseScreen extends ConsumerStatefulWidget {
  const PassphraseScreen({super.key, this.current});

  final BackupKeys? current;

  @override
  ConsumerState<PassphraseScreen> createState() => _PassphraseScreenState();
}

class _PassphraseScreenState extends ConsumerState<PassphraseScreen> {
  final _current = TextEditingController();
  final _passphrase = TextEditingController();
  final _repeat = TextEditingController();
  bool _busy = false;
  bool _wrongCurrent = false;

  bool get _changing => widget.current != null;

  @override
  void initState() {
    super.initState();
    _current.addListener(() => setState(() => _wrongCurrent = false));
    _passphrase.addListener(_changed);
    _repeat.addListener(_changed);
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    _current.dispose();
    _passphrase.dispose();
    _repeat.dispose();
    super.dispose();
  }

  Future<void> _done() async {
    setState(() => _busy = true);
    final navigator = Navigator.of(context);
    Object? result;
    final worked = await saveOrShowError(context, () async {
      final crypto = ref.read(backupCryptoProvider);
      if (_changing) {
        if (!await crypto.opens(widget.current!, _current.text)) return;
        await ref
            .read(backupProvider.notifier)
            .changePassphrase(_passphrase.text);
        result = true;
      } else {
        result = await crypto.newKeys(
          passphrase: _passphrase.text,
          recoveryCode: BackupCrypto.newRecoveryCode(),
        );
      }
    });
    if (!mounted) return;
    if (result != null) return navigator.pop(result);
    setState(() {
      _busy = false;
      _wrongCurrent = worked;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strength = PassphraseStrength.of(_passphrase.text);
    final matches = _repeat.text == _passphrase.text;
    final ready =
        strength.accepted &&
        matches &&
        (!_changing || _current.text.isNotEmpty) &&
        !_busy;
    return Scaffold(
      appBar: AppBar(
        leading: const CloseButton(),
        title: _changing
            ? Text(context.tr('changePassphrase'))
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.tr('protectBackup')),
                  Text(
                    context.tr('passphraseStep'),
                    style: theme.textTheme.bodySmall!.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                children: [
                  if (_changing) ...[
                    CaptionedField(
                      caption: context.tr('currentPassphrase'),
                      errorText: _wrongCurrent
                          ? context.tr('passphraseCheckHint')
                          : null,
                      child: SecretField(
                        key: const Key('currentPassphrase'),
                        controller: _current,
                        error: _wrongCurrent,
                      ),
                    ),
                    const SizedBox(height: 20),
                  ] else ...[
                    Text(
                      context.tr('passphraseIntro'),
                      style: theme.textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 20),
                  ],
                  CaptionedField(
                    caption: context.tr(
                      _changing ? 'newPassphrase' : 'passphrase',
                    ),
                    child: SecretField(
                      key: const Key('passphrase'),
                      controller: _passphrase,
                    ),
                  ),
                  // Always one child, so the field below keeps its place (and
                  // what is being typed) when the meter comes or goes.
                  if (_passphrase.text.isEmpty)
                    const SizedBox.shrink()
                  else
                    Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: StrengthMeter(
                        filled: strength.index,
                        label: context.tr('strength.${strength.name}'),
                      ),
                    ),
                  const SizedBox(height: 20),
                  CaptionedField(
                    caption: context.tr(
                      _changing ? 'repeatNewPassphrase' : 'repeatPassphrase',
                    ),
                    errorText: _repeat.text.isEmpty || matches
                        ? null
                        : context.tr('passphrasesDiffer'),
                    child: SecretField(
                      key: const Key('repeatPassphrase'),
                      controller: _repeat,
                      error: _repeat.text.isNotEmpty && !matches,
                    ),
                  ),
                  const SizedBox(height: 20),
                  InfoBanner(
                    icon: _changing
                        ? Icons.info_outline
                        : Icons.shield_outlined,
                    text: context.tr(
                      _changing ? 'oldBackupsNote' : 'passphraseNote',
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: PillButton(
                label: context.tr(
                  _changing ? 'changePassphrase' : 'continueToCode',
                ),
                onPressed: ready ? _done : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A Passphrase or Recovery Code field: hidden, with an eye to show it, and
/// amber with [error].
class SecretField extends StatefulWidget {
  const SecretField({
    super.key,
    required this.controller,
    this.error = false,
    this.hidden = true,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final bool error;

  /// A Recovery Code is shown as it is typed: it is copied from paper.
  final bool hidden;
  final VoidCallback? onSubmitted;

  @override
  State<SecretField> createState() => _SecretFieldState();
}

class _SecretFieldState extends State<SecretField> {
  bool _shown = false;

  @override
  Widget build(BuildContext context) {
    final amber = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(
        color: Theme.of(context).colorScheme.error,
        width: 2,
      ),
    );
    return TextField(
      controller: widget.controller,
      obscureText: widget.hidden && !_shown,
      // The keyboard must not learn or fix a secret.
      autocorrect: false,
      enableSuggestions: false,
      textCapitalization: widget.hidden
          ? TextCapitalization.none
          : TextCapitalization.characters,
      onSubmitted: (_) => widget.onSubmitted?.call(),
      decoration: InputDecoration(
        enabledBorder: widget.error ? amber : null,
        focusedBorder: widget.error ? amber : null,
        suffixIcon: widget.hidden
            ? IconButton(
                tooltip: context.tr(
                  _shown ? 'hidePassphrase' : 'showPassphrase',
                ),
                icon: Icon(
                  _shown
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
                onPressed: () => setState(() => _shown = !_shown),
              )
            : null,
      ),
    );
  }
}
