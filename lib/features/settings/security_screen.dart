import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/backup_crypto.dart';
import '../../core/digits.dart';
import '../../core/motion/page_route.dart';
import '../../core/save_or_show_error.dart';
import '../../core/widgets/rows.dart';
import '../../core/widgets/snackbars.dart';
import '../../core/widgets/widgets.dart';
import '../app_lock/app_lock_providers.dart';
import '../app_lock/pin_entry.dart';
import '../app_lock/pin_flow_screen.dart';
import '../backup/backup_providers.dart';
import '../backup/conflict_policy_control.dart';
import '../backup/conflicts_screen.dart';
import '../backup/import_flow.dart';
import '../backup/passphrase_screen.dart';
import '../backup/recovery_code_screen.dart';
import '../sync/sync_start_screen.dart';

/// Security and backup, from Settings (canvas Security).
class SecurityScreen extends ConsumerWidget {
  const SecurityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final lock = ref.watch(appLockProvider).lock;
    final canUseFingerprint =
        ref.watch(fingerprintAvailableProvider).value ?? false;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('settingsSecurity'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          SectionCaption(context.tr('appLock')),
          InsetGroupedRows(
            children: [
              ToggleRow(
                key: const Key('securityAppLock'),
                icon: Icons.lock_outline,
                title: context.tr('appLock'),
                value: lock != null,
                onChanged: (on) =>
                    showPinFlow(context, on ? PinFlow.set : PinFlow.turnOff),
              ),
              if (lock != null && (canUseFingerprint || lock.fingerprint))
                ToggleRow(
                  key: const Key('securityFingerprint'),
                  icon: ref.biometricIcon,
                  title: ref.biometric(context, 'unlockWithFingerprint'),
                  value: lock.fingerprint,
                  onChanged: (on) {
                    final words = fingerprintWords(context);
                    saveOrShowError(
                      context,
                      () => ref
                          .read(appLockProvider.notifier)
                          .setFingerprint(on, words: words),
                    );
                  },
                ),
              if (lock != null)
                NavRow(
                  key: const Key('securityChangePin'),
                  icon: Icons.pin_outlined,
                  title: context.tr('changePin'),
                  onTap: () => showPinFlow(context, PinFlow.change),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text(
              context.tr('appLockHint'),
              style: theme.textTheme.bodySmall!.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 16),
          const _BackupRows(),
        ],
      ),
    );
  }
}

/// Backup and Import a Backup (canvas Security).
class _BackupRows extends ConsumerStatefulWidget {
  const _BackupRows();

  @override
  ConsumerState<_BackupRows> createState() => _BackupRowsState();
}

class _BackupRowsState extends ConsumerState<_BackupRows> {
  /// One Backup job at a time.
  bool _busy = false;

  Future<void> _run(Future<void> Function() job) async {
    if (_busy) return;
    setState(() => _busy = true);
    await saveOrShowError(context, job);
    if (mounted) setState(() => _busy = false);
  }

  Future<T?> _open<T>(Widget screen) =>
      Navigator.of(context).push<T>(MotionPageRoute(builder: (_) => screen));

  /// The first export sets the Passphrase and shows the Recovery Code; the
  /// keys are kept only once the user says the code is saved.
  Future<void> _export() async {
    final backup = ref.read(backupProvider.notifier);
    if ((await ref.read(backupProvider.future)).keys == null) {
      if (!mounted) return;
      final keys = await _open<BackupKeys>(const PassphraseScreen());
      if (keys == null || !mounted) return;
      final saved = await _open<bool>(
        RecoveryCodeScreen(code: keys.recoveryCode),
      );
      if (saved != true) return;
      await backup.saveKeys(keys);
    }
    if (await backup.export()) _say('backupSaved');
  }

  Future<void> _import({required bool replace}) =>
      // From the file picker on: a Backup opened meanwhile waits.
      ref.read(importingProvider.notifier).during(() async {
        final file = await ref.read(phoneFilesProvider).pick();
        if (file == null || !mounted) return;
        await importBackup(context, ref, file, replace: replace);
      });

  void _say(String key) {
    if (!mounted) return;
    showInfoSnackbar(ScaffoldMessenger.of(context), context.tr(key));
  }

  @override
  Widget build(BuildContext context) {
    final (:keys, :last) =
        ref.watch(backupProvider).value ?? (keys: null, last: null);
    final conflicts = ref.watch(conflictsProvider).value?.length ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionCaption(context.tr('backup')),
        InsetGroupedRows(
          children: [
            NavRow(
              key: const Key('exportBackup'),
              icon: Icons.download_outlined,
              title: context.tr('exportBackup'),
              subtitle: _busy
                  ? context.tr('working')
                  : last == null
                  ? context.tr('noBackupYet')
                  : context.tr(
                      'lastBackup',
                      args: [
                        backupDay(context, ref, last.made),
                        recordCount(context, ref, last.records),
                      ],
                    ),
              onTap: () => _run(_export),
            ),
            if (keys != null) ...[
              NavRow(
                key: const Key('recoveryCodeRow'),
                icon: Icons.shield_outlined,
                title: context.tr('recoveryCode'),
                value: context.tr('saved'),
                onTap: () =>
                    _open<bool>(RecoveryCodeScreen(code: keys.recoveryCode)),
              ),
              NavRow(
                key: const Key('changePassphrase'),
                icon: Icons.password_outlined,
                title: context.tr('changePassphrase'),
                onTap: () async {
                  if (await _open<bool>(PassphraseScreen(current: keys)) ??
                      false) {
                    _say('passphraseChanged');
                  }
                },
              ),
            ],
          ],
        ),
        const SizedBox(height: 16),
        SectionCaption(context.tr('sync')),
        InsetGroupedRows(
          children: [
            NavRow(
              key: const Key('syncRow'),
              icon: Icons.sync,
              iconColor: Theme.of(context).colorScheme.primary,
              title: context.tr('syncRow'),
              subtitle: context.tr('syncRowSub'),
              onTap: () => _open<void>(const SyncStartScreen()),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SectionCaption(context.tr('importBackup')),
        InsetGroupedRows(
          children: [
            if (conflicts > 0)
              NavRow(
                key: const Key('conflicts'),
                icon: Icons.flag_outlined,
                iconColor: Theme.of(context).colorScheme.error,
                title: context.tr('conflicts'),
                subtitle: ref.digits(
                  context.plural('conflictsToReview', conflicts),
                ),
                onTap: () => _open<void>(const ConflictsScreen()),
              ),
            NavRow(
              key: const Key('mergeImport'),
              icon: Icons.merge_type,
              title: context.tr('mergeImport'),
              subtitle: context.tr('mergeImportHint'),
              onTap: () => _run(() => _import(replace: false)),
            ),
            NavRow(
              key: const Key('replaceImport'),
              icon: Icons.restore_outlined,
              iconColor: Theme.of(context).colorScheme.error,
              title: context.tr('replaceImport'),
              subtitle: context.tr('replaceImportHint'),
              onTap: () => _run(() => _import(replace: true)),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const ConflictPolicyControl(),
      ],
    );
  }
}
