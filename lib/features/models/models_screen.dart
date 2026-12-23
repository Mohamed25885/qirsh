import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_money.dart';
import '../../core/phone_room.dart';
import '../../core/widgets/confirm_sheet.dart';
import '../../core/widgets/info_banner.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/projected_bar.dart';
import '../../core/widgets/rows.dart';
import '../../core/widgets/widgets.dart';
import '../../domain/on_device_model.dart';
import '../reading/reading_queue.dart';
import 'model_controller.dart';

/// On-device models (canvas `Models`, `ModelStates`): the beta's switch, and
/// the one model it can download (ADR 0063).
class ModelsScreen extends ConsumerWidget {
  const ModelsScreen({super.key});

  Future<void> _setBeta(WidgetRef ref, bool on) async {
    final beta = ref.read(modelBetaProvider.notifier);
    if (!on) await ref.read(modelProvider.notifier).stop();
    final queue = ref.read(readingQueueProvider);
    await beta.set(on);
    // With no model, no message waits for it any longer.
    if (!on) await queue.forgetMessages();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final on = ref.watch(modelBetaProvider).value ?? false;
    final here = ref.watch(modelProvider).step != ModelStep.none;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('models.title'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 16),
            child: Text(context.tr('models.intro')),
          ),
          InsetGroupedRows(
            children: [
              ToggleRow(
                key: const Key('modelBeta'),
                icon: Icons.science_outlined,
                title: context.tr('models.beta'),
                subtitle: context.tr('models.betaHint'),
                value: on,
                onChanged: (on) => _setBeta(ref, on),
              ),
              ToggleRow(
                key: const Key('modelWifiOnly'),
                icon: Icons.wifi,
                title: context.tr('models.wifiOnly'),
                subtitle: context.tr('models.wifiOnlyHint'),
                value: ref.watch(modelWifiOnlyProvider).value ?? true,
                onChanged: ref.read(modelProvider.notifier).setWifiOnly,
              ),
            ],
          ),
          // One that is on the phone can be deleted with the beta off.
          if (on || here) ...[
            const SizedBox(height: 24),
            SectionCaption(context.tr('models.caption')),
            const SizedBox(height: 8),
            _ModelCard(on: on),
          ],
          const SizedBox(height: 16),
          InfoBanner(
            icon: Icons.lock_outline,
            text: context.tr('models.privacy'),
          ),
        ],
      ),
    );
  }
}

class _ModelCard extends ConsumerWidget {
  const _ModelCard({required this.on});

  final bool on;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final model = ref.read(modelProvider.notifier);
    final queue = ref.read(readingQueueProvider);
    final sure = await showConfirmSheet(
      context,
      title: context.tr('models.deleteTitle'),
      message: context.tr('models.deleteBody'),
      confirmLabel: context.tr('delete'),
      cancelLabel: context.tr('cancel'),
    );
    if (!sure) return;
    await model.remove();
    await queue.forgetMessages();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = theme.textTheme.bodySmall!.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final model = ref.watch(offeredModelProvider);
    final (:step, :part) = ref.watch(modelProvider);
    final control = ref.read(modelProvider.notifier);
    final wifiOnly = ref.watch(modelWifiOnlyProvider).value ?? true;

    String size(num bytes) => bytes >= 1e9
        ? context.tr(
            'models.gb',
            args: [ref.digits((bytes / 1e9).toStringAsFixed(1))],
          )
        : context.tr('models.mb', args: [ref.digits('${bytes ~/ 1e6}')]);
    final arrived = context.tr(
      'models.part',
      args: [size(part * model.bytes), size(model.bytes)],
    );
    Widget button(
      String label,
      VoidCallback? press, {
      Color? color,
      IconData? icon,
    }) {
      final style = TextButton.styleFrom(foregroundColor: color);
      final text = Text(context.tr(label));
      return icon == null
          ? TextButton(style: style, onPressed: press, child: text)
          : TextButton.icon(
              style: style,
              onPressed: press,
              icon: Icon(icon),
              label: text,
            );
    }

    final retry = button(
      'models.retry',
      on ? control.resume : null,
      color: scheme.error,
      icon: Icons.refresh,
    );

    final state = switch (step) {
      ModelStep.none => null,
      ModelStep.waiting => _StateRow(
        icon: wifiOnly ? Icons.wifi : Icons.cloud_outlined,
        title: context.tr(wifiOnly ? 'models.waitingWifi' : 'models.waiting'),
        detail: context.tr(
          'models.waitingHint',
          args: [part > 0 ? arrived : size(model.bytes)],
        ),
        action: button('cancel', control.remove),
      ),
      ModelStep.downloading => _StateRow(
        icon: Icons.download_outlined,
        title: context.tr(
          'models.downloading',
          args: [ref.digits('${(part * 100).floor()}')],
        ),
        detail: arrived,
        action: button('models.pause', control.pause, icon: Icons.pause),
        part: part,
      ),
      ModelStep.paused => _StateRow(
        icon: Icons.pause,
        title: context.tr('models.paused'),
        detail: arrived,
        action: button(
          'models.resume',
          on ? control.resume : null,
          icon: Icons.play_arrow_outlined,
        ),
        part: part,
      ),
      ModelStep.checking => _StateRow(
        icon: Icons.shield_outlined,
        title: context.tr('models.checking'),
        detail: context.tr('models.checkingHint'),
        part: 1,
      ),
      ModelStep.ready => _StateRow(
        icon: Icons.check,
        title: context.tr('models.ready'),
        detail: context.tr('models.readyHint', args: [isolate(model.name)]),
      ),
      ModelStep.damaged => _StateRow(
        icon: Icons.warning_amber_outlined,
        color: scheme.error,
        title: context.tr('models.damaged'),
        detail: context.tr('models.damagedHint'),
        action: retry,
      ),
      ModelStep.failed => _StateRow(
        icon: Icons.warning_amber_outlined,
        color: scheme.error,
        title: context.tr('models.failed'),
        detail: context.tr('models.failedHint'),
        action: retry,
      ),
    };
    final phone = ref.watch(phoneRoomProvider).value;
    final obstacle = state == null && phone != null
        ? obstacleTo(model, phone)
        : null;

    return InsetGroupedRows(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.memory, color: scheme.primary),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              model.name,
                              textDirection: TextDirection.ltr,
                              style: theme.textTheme.titleMedium,
                            ),
                            Text(size(model.bytes), style: muted),
                          ],
                        ),
                        Text(context.tr('models.languages'), style: muted),
                        Text(
                          context.tr(
                            'models.licence',
                            args: [isolate(model.licence)],
                          ),
                          style: muted,
                        ),
                        if (obstacle != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              context.tr(
                                'models.obstacle.${obstacle.name}',
                                args: [
                                  if (obstacle == ModelObstacle.space)
                                    size(spaceFor(model)),
                                ],
                              ),
                              key: const Key('modelObstacle'),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              if (state == null) ...[
                const SizedBox(height: 16),
                PillButton(
                  key: const Key('modelDownload'),
                  kind: PillKind.outlined,
                  icon: Icons.download_outlined,
                  label: context.tr('models.download'),
                  // Room can be made, and is looked at again on a tap.
                  onPressed: obstacle == null || obstacle == ModelObstacle.space
                      ? control.download
                      : null,
                ),
              ],
            ],
          ),
        ),
        ?state,
        if (step == ModelStep.ready ||
            step == ModelStep.paused ||
            step == ModelStep.failed)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    context.tr(
                      'models.storage',
                      args: [size(part * model.bytes)],
                    ),
                    style: muted,
                  ),
                ),
                button(
                  'delete',
                  () => _delete(context, ref),
                  color: scheme.error,
                  icon: Icons.delete_outline,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// How the model stands (canvas `ModelStates`).
class _StateRow extends StatelessWidget {
  const _StateRow({
    required this.icon,
    required this.title,
    required this.detail,
    this.action,
    this.color,
    this.part,
  });

  final IconData icon;
  final String title;
  final String detail;
  final Widget? action;
  final Color? color;

  /// How far the bar under it is, from 0 to 1. None without it.
  final double? part;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color ?? theme.colorScheme.primary),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleMedium),
                    Text(
                      detail,
                      style: theme.textTheme.bodySmall!.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          // Under the words: beside them it is too wide on a small phone.
          if (action case final action?)
            Align(alignment: AlignmentDirectional.centerEnd, child: action),
          if (part case final part?) ...[
            const SizedBox(height: 12),
            ProjectedBar(confirmed: part, projected: 0),
          ],
        ],
      ),
    );
  }
}
