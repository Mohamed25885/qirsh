import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/snackbars.dart';

/// How to have an iPhone hand the bank's messages to Qirsh (canvas
/// `IosBankSetup`, ADR 0033): no app there can read them itself, so the user
/// makes an automation in Shortcuts.
class IphoneBankSetupScreen extends ConsumerWidget {
  const IphoneBankSetupScreen({super.key});

  Future<void> _openShortcuts(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final failed = context.tr('iphoneBank.notOpened');
    var opened = false;
    try {
      opened =
          await const MethodChannel('qirsh/phone')
              .invokeMethod<bool>('openShortcuts') ??
          false;
    } on Object catch (e) {
      debugPrint('Opening Shortcuts failed: ${e.runtimeType}');
    }
    if (!opened) showInfoSnackbar(messenger, failed);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium!.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('iphoneBank.title'))),
      body: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                children: [
                  Text(ref.digits(context.tr('iphoneBank.time')), style: muted),
                  const SizedBox(height: 12),
                  Text(context.tr('iphoneBank.intro')),
                  for (var i = 1; i <= 5; i++)
                    Padding(
                      padding: const EdgeInsets.only(top: 24),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 14,
                        children: [
                          CircleAvatar(
                            radius: 15,
                            backgroundColor:
                                theme.colorScheme.secondaryContainer,
                            foregroundColor:
                                theme.colorScheme.onSecondaryContainer,
                            child: Text(
                              ref.digits('$i'),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  context.tr('iphoneBank.step$i'),
                                  style: theme.textTheme.bodyLarge!.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  context.tr('iphoneBank.step${i}Hint'),
                                  style: muted,
                                ),
                                // What the Shortcuts app shows.
                                if (i == 2 || i == 4)
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      12,
                                      10,
                                      12,
                                      0,
                                    ),
                                    child: Text(
                                      context.tr('iphoneBank.step${i}Shown'),
                                      style: const TextStyle(
                                        fontFamily: 'monospace',
                                        fontFamilyFallback: ['Menlo'],
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: PillButton(
                key: const Key('openShortcuts'),
                label: context.tr('iphoneBank.open'),
                onPressed: () => _openShortcuts(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
