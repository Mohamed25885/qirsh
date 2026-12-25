import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/widgets/coin_mark.dart';
import '../../data/phone_sync.dart';

/// A screen of the Sync: an optional app bar with a close button, or a [back]
/// arrow, a body that scrolls, and the [actions] pinned under it.
class SyncPage extends StatelessWidget {
  const SyncPage({
    super.key,
    this.title,
    this.onClose,
    this.back = false,
    required this.children,
    this.actions = const [],
  });

  final String? title;

  /// Null while it can't be closed: then there is no app bar.
  final VoidCallback? onClose;
  final bool back;
  final List<Widget> children;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: onClose == null
        ? null
        : AppBar(
            leading: back
                ? BackButton(onPressed: onClose)
                : CloseButton(onPressed: onClose),
            // Whole, if smaller, on a small phone with large text.
            title: title == null
                ? null
                : FittedBox(fit: BoxFit.scaleDown, child: Text(title!)),
          ),
    body: SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
          if (actions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: actions,
              ),
            ),
        ],
      ),
    ),
  );
}

/// The title at the top of a screen that asks something: 26 light, mostly over
/// a line or two. Read out when the screen comes.
class SyncQuestion extends StatelessWidget {
  const SyncQuestion({super.key, required this.title, this.body});

  final String title;
  final String? body;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          Semantics(
            header: true,
            liveRegion: true,
            child: Text(
              title,
              style: text.headlineSmall!.copyWith(
                fontSize: 26,
                fontWeight: FontWeight.w300,
              ),
            ),
          ),
          if (body case final body?)
            Text(body, style: text.bodyMedium!.copyWith(fontSize: 15)),
        ],
      ),
    );
  }
}

/// The Budgets empty state's layout: an 88 disc, 24 light and one muted
/// paragraph. An amber disc when the Sync [stopped].
class SyncMessage extends StatelessWidget {
  const SyncMessage({
    super.key,
    required this.icon,
    required this.title,
    this.body,
    this.stopped = false,
  });

  final IconData icon;
  final String title;
  final String? body;
  final bool stopped;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        12,
        // 88 on the canvas's phone, less on a small one.
        (MediaQuery.heightOf(context) * .1).clamp(24, 88),
        12,
        24,
      ),
      child: Column(
        children: [
          CoinMark(icon: icon, stopped: stopped),
          const SizedBox(height: 22),
          Semantics(
            header: true,
            liveRegion: true,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall!.copyWith(
                fontSize: 24,
                fontWeight: FontWeight.w300,
              ),
            ),
          ),
          if (body != null) ...[
            const SizedBox(height: 10),
            Text(
              body!,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium!.copyWith(
                fontSize: 15,
                height: 1.6,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// This phone at the start and the other one: a phone that changes is filled
/// with a check, one that doesn't has a dash. Read out as one sentence.
class PhonePair extends StatelessWidget {
  const PhonePair({super.key, required this.oneWay});

  /// Only this phone changes.
  final bool oneWay;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    Widget phone(String name, {required bool changes}) => Expanded(
      child: Column(
        spacing: 10,
        children: [
          Container(
            width: 62,
            height: 108,
            decoration: BoxDecoration(
              color: changes ? scheme.secondaryContainer : null,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: changes ? scheme.primary : scheme.outline,
                width: 2,
              ),
            ),
            child: Icon(
              changes ? Icons.check : Icons.remove,
              size: 22,
              color: changes ? scheme.primary : scheme.outline,
            ),
          ),
          Text(
            context.tr(name),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium!.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
    // Both icons turn round by themselves in Arabic.
    Widget arrow(IconData icon) => Icon(icon, size: 32, color: scheme.primary);
    return Semantics(
      image: true,
      label: context.tr(oneWay ? 'syncOneChanges' : 'syncBothChange'),
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Row(
          children: [
            phone('thisPhone', changes: true),
            Column(
              children: [
                if (!oneWay) arrow(Icons.arrow_forward),
                arrow(Icons.arrow_back),
                const SizedBox(height: 28),
              ],
            ),
            phone('otherPhone', changes: !oneWay),
          ],
        ),
      ),
    );
  }
}

/// The four steps of a Sync: done, now and to come. No percentage, spinner or
/// time. [saves] is false on a phone that only sends.
class SyncSteps extends StatelessWidget {
  const SyncSteps({super.key, required this.now, this.saves = true});

  final SyncStep now;
  final bool saves;

  static const _names = {
    SyncStep.connected: 'syncStepConnected',
    SyncStep.copying: 'syncStepCopy',
    SyncStep.checking: 'syncStepCheck',
    SyncStep.saving: 'syncStepSave',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        children: [
          for (final MapEntry(key: step, value: name) in _names.entries)
            if (saves || step != SyncStep.saving)
              Semantics(
                container: true,
                checked: step.index < now.index ? true : null,
                liveRegion: step == now,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 11,
                  ),
                  child: Row(
                    spacing: 12,
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: step.index < now.index ? scheme.primary : null,
                          border: step.index < now.index
                              ? null
                              : Border.all(
                                  width: 2,
                                  color: step == now
                                      ? scheme.primary
                                      : scheme.outlineVariant,
                                ),
                        ),
                        child: step.index < now.index
                            ? Icon(
                                Icons.check,
                                size: 16,
                                color: scheme.onPrimary,
                              )
                            : step == now
                            ? Icon(
                                Icons.circle,
                                size: 10,
                                color: scheme.primary,
                              )
                            : null,
                      ),
                      Expanded(
                        child: Text(
                          context.tr(name),
                          style: theme.textTheme.bodyLarge!.copyWith(
                            fontSize: 15,
                            fontWeight: step == now ? FontWeight.w600 : null,
                            color: step.index > now.index
                                ? scheme.onSurfaceVariant
                                : null,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

/// The code to scan: black on white in both themes, because scanners need it,
/// and never mirrored.
class SyncCode extends StatelessWidget {
  const SyncCode({super.key, required this.code});

  final String code;

  @override
  Widget build(BuildContext context) => Center(
    child: Semantics(
      label: context.tr('syncCodeQr'),
      image: true,
      child: Container(
        width: 260,
        height: 260,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: CustomPaint(
          painter: QrPainter(
            data: code,
            version: QrVersions.auto,
            errorCorrectionLevel: QrErrorCorrectLevel.M,
            gapless: true,
          ),
        ),
      ),
    ),
  );
}

/// Four corners, 250 square, with all around them darkened so that they and
/// the words show over any picture. Amber for a code that isn't ours.
class ScanFrame extends StatelessWidget {
  const ScanFrame({super.key, required this.wrong});

  final bool wrong;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size.square(250),
    painter: _Corners(
      wrong ? Theme.of(context).colorScheme.error : Colors.white,
    ),
  );
}

class _Corners extends CustomPainter {
  const _Corners(this.colour);

  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = Offset.zero & size;
    const radius = Radius.circular(20);
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(frame.inflate(3000))
        ..addRRect(RRect.fromRectAndRadius(frame, radius)),
      Paint()..color = const Color(0x990B0F18),
    );
    final line = Paint()
      ..color = colour
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    final corner = Path()
      ..moveTo(2, 44)
      ..lineTo(2, 20)
      ..arcToPoint(const Offset(20, 2), radius: const Radius.circular(18))
      ..lineTo(44, 2);
    for (final (x, y) in [(1.0, 1.0), (-1.0, 1.0), (1.0, -1.0), (-1.0, -1.0)]) {
      canvas
        ..save()
        ..translate(x < 0 ? size.width : 0, y < 0 ? size.height : 0)
        ..scale(x, y)
        ..drawPath(corner, line)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_Corners old) => old.colour != colour;
}
