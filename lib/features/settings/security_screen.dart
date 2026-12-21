import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/save_or_show_error.dart';
import '../../core/widgets/rows.dart';
import '../../core/widgets/widgets.dart';
import '../app_lock/app_lock_providers.dart';
import '../app_lock/pin_entry.dart';
import '../app_lock/pin_flow_screen.dart';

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
                  icon: Icons.fingerprint,
                  title: context.tr('unlockWithFingerprint'),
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
        ],
      ),
    );
  }
}
