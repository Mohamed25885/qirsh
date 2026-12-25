import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/backup_crypto.dart';
import '../../core/motion/page_route.dart';
import '../../core/save_or_show_error.dart';
import '../../core/widgets/captioned_field.dart';
import '../../core/widgets/info_banner.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/rows.dart';
import '../../core/widgets/secret_field.dart';
import '../../core/widgets/strength_meter.dart';
import '../../core/widgets/widgets.dart';
import '../../data/providers.dart';
import '../../domain/passphrase_strength.dart';
import 'backup_providers.dart';
import 'recovery_code_screen.dart';

/// Chooses the Passphrase (canvas PassphraseSet), or changes it (canvas
/// PassphraseChange) when [current] is set. Setting pops the new keys, which
/// nothing keeps yet; changing saves them and pops true. [forSync]: the first
/// one is for a Sync, not a Backup (canvas SyncPassphraseNew).
class PassphraseScreen extends ConsumerStatefulWidget {
  const PassphraseScreen({super.key, this.current, this.forSync = false});

  final BackupKeys? current;
  final bool forSync;

  @override
  ConsumerState<PassphraseScreen> createState() => _PassphraseScreenState();
}

class _PassphraseScreenState extends ConsumerState<PassphraseScreen> {
  final _current = TextEditingController();
  final _passphrase = TextEditingController();
  final _repeat = TextEditingController();
  bool _busy = false;
  bool _wrongCurrent = false;

  /// A lost phone knows the Recovery Code too, so it changes as well (canvas
  /// PassphraseLostPhone).
  bool _lostPhone = false;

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
    final passphrase = _passphrase.text;
    final navigator = Navigator.of(context);
    Object? result;
    var wrong = false;
    await saveOrShowError(context, () async {
      final crypto = ref.read(backupCryptoProvider);
      if (_changing) {
        if (!await crypto.opens(widget.current!, _current.text)) {
          wrong = true;
          return;
        }
        final backup = ref.read(backupProvider.notifier);
        final keys = await backup.changedKeys(
          passphrase,
          newRecoveryCode: _lostPhone,
        );
        // Kept only once the new code is: leaving halfway changes nothing.
        if (_lostPhone) {
          final saved = await navigator.push<bool>(
            MotionPageRoute(
              builder: (_) =>
                  RecoveryCodeScreen(code: keys.recoveryCode, replaces: true),
            ),
          );
          if (saved != true) return;
        }
        await backup.saveKeys(keys);
        result = true;
      } else {
        result = await crypto.newKeys(
          passphrase: passphrase,
          recoveryCode: BackupCrypto.newRecoveryCode(),
          now: ref.read(clockProvider)(),
        );
      }
    });
    if (!mounted) return;
    if (result != null) return navigator.pop(result);
    setState(() {
      _busy = false;
      _wrongCurrent = wrong;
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
    return PopScope(
      // Leaving half way would hide whether the Passphrase changed.
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(
          leading: const CloseButton(),
          title: _changing
              ? Text(context.tr('changePassphrase'))
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr(
                        widget.forSync
                            ? 'syncCreatePassphrase'
                            : 'protectBackup',
                      ),
                    ),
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
                          enabled: !_busy,
                          error: _wrongCurrent,
                        ),
                      ),
                      const SizedBox(height: 20),
                    ] else ...[
                      Text(
                        context.tr(
                          widget.forSync
                              ? 'syncPassphraseIntro'
                              : 'passphraseIntro',
                        ),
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
                        enabled: !_busy,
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
                        enabled: !_busy,
                        error: _repeat.text.isNotEmpty && !matches,
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (_changing) ...[
                      InsetGroupedRows(
                        children: [
                          ToggleRow(
                            key: const Key('lostPhone'),
                            icon: Icons.smartphone_outlined,
                            title: context.tr('lostPhone'),
                            subtitle: context.tr('lostPhoneSub'),
                            value: _lostPhone,
                            onChanged: _busy
                                ? null
                                : (on) => setState(() => _lostPhone = on),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                    ],
                    InfoBanner(
                      icon: _changing
                          ? Icons.info_outline
                          : Icons.shield_outlined,
                      text: context.tr(
                        _lostPhone
                            ? 'lostPhoneNote'
                            : _changing
                            ? 'oldBackupsNote'
                            : widget.forSync
                            ? 'syncPassphraseNote'
                            : 'passphraseNote',
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: PillButton(
                  label: context.tr(
                    _changing && !_lostPhone
                        ? 'changePassphrase'
                        : 'continueToCode',
                  ),
                  onPressed: ready ? _done : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
