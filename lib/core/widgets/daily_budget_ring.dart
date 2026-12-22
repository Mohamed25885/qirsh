import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../domain/money.dart';
import '../motion/motion.dart';
import 'big_money.dart';

/// The Daily Budget ring (canvas Trip): what is left today inside a circle
/// that fills with what was spent, clockwise in every language. Amber and
/// full once today is over.
class DailyBudgetRing extends StatelessWidget {
  const DailyBudgetRing({
    super.key,
    required this.spent,
    required this.left,
    required this.label,
  });

  /// The part of the Daily Budget spent today, 0 to 1 (clamped).
  final double spent;

  /// Zero once today is over.
  final Money left;

  /// Under the amount: "left today", or how far over.
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return SizedBox.square(
      dimension: 144,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: spent.clamp(0.0, 1.0)),
        duration: Motion.duration(context, Motion.fill),
        curve: Motion.emphasizedDecelerate,
        builder: (context, value, child) => CustomPaint(
          painter: _RingPainter(
            value,
            track: scheme.surfaceContainerHigh,
            fill: spent >= 1 && left.minorUnits == 0
                ? scheme.error
                : scheme.primary,
          ),
          child: child,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FittedBox(fit: BoxFit.scaleDown, child: BigMoney(left, size: 34)),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall!.copyWith(
                  fontSize: 12,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.value, {required this.track, required this.fill});

  final double value;
  final Color track;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(8);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round
      ..color = track;
    canvas.drawArc(rect, 0, 2 * pi, false, paint);
    if (value > 0) {
      canvas.drawArc(rect, -pi / 2, 2 * pi * value, false, paint..color = fill);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.value != value || old.track != track || old.fill != fill;
}
