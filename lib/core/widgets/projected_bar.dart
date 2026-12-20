import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// A bar of a budget or a Category Limit (canvas Main, BudgetSet, CompRows):
/// a rounded surfaceContainerHigh track with the confirmed spending in
/// primary from the start side, then the Pending amount as a striped segment
/// (primary at 53%, 3 on and 3 off at 135 degrees). Pending is never counted
/// as spent. In Arabic the fill starts on the right.
class ProjectedBar extends StatelessWidget {
  const ProjectedBar({
    super.key,
    required this.confirmed,
    required this.projected,
    this.height = 6,
    this.color,
  });

  /// Fractions of the limit, 0 to 1 (clamped).
  final double confirmed;
  final double projected;
  final double height;

  /// The fill's colour; the primary colour unless over a limit (amber).
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fill = color ?? scheme.primary;
    return ClipRRect(
      borderRadius: BorderRadius.circular(height / 2),
      child: SizedBox(
        height: height,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final c = confirmed.clamp(0.0, 1.0);
            final p = projected.clamp(0.0, 1.0 - c);
            return Stack(
              children: [
                Positioned.fill(
                  child: ColoredBox(color: scheme.surfaceContainerHigh),
                ),
                if (c > 0)
                  PositionedDirectional(
                    start: 0,
                    top: 0,
                    bottom: 0,
                    width: width * c,
                    child: ColoredBox(
                      key: const Key('projectedBar.confirmed'),
                      color: fill,
                    ),
                  ),
                if (p > 0)
                  PositionedDirectional(
                    start: width * c,
                    top: 0,
                    bottom: 0,
                    width: width * p,
                    child: CustomPaint(
                      key: const Key('projectedBar.projected'),
                      painter: _StripesPainter(
                        fill.withValues(alpha: 0x88 / 0xff),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _StripesPainter extends CustomPainter {
  _StripesPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3;
    final span = math.max(size.width, size.height);
    for (var x = -span; x < size.width + span; x += 6) {
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height, 0),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_StripesPainter oldDelegate) => oldDelegate.color != color;
}
