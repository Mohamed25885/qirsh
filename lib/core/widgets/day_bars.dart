import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../motion/motion.dart';

/// A bar for each day of a Trip against its Daily Budget, a dashed line
/// (canvas Trip). The first day is at the start side. Days with nothing spent
/// are a stub.
class DayBars extends StatelessWidget {
  const DayBars({
    super.key,
    required this.days,
    required this.budget,
    this.today,
    required this.semanticLabel,
  });

  /// What was spent on each day, in one unit with [budget].
  final List<int> days;
  final int budget;

  /// The index of today, drawn in full primary; the others are fainter. Null
  /// once the Trip is over: every bar is full, amber over the line.
  final int? today;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: semanticLabel,
      container: true,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: Motion.duration(context, Motion.fill),
        curve: Motion.emphasizedDecelerate,
        builder: (context, value, _) => CustomPaint(
          size: const Size(double.infinity, 110),
          painter: _BarsPainter(
            days: days,
            budget: budget,
            today: today,
            value: value,
            rtl: Directionality.of(context) == TextDirection.rtl,
            bar: scheme.primary,
            stub: scheme.surfaceContainerHigh,
            line: scheme.onSurfaceVariant,
            over: scheme.error,
          ),
        ),
      ),
    );
  }
}

class _BarsPainter extends CustomPainter {
  _BarsPainter({
    required this.days,
    required this.budget,
    required this.today,
    required this.value,
    required this.rtl,
    required this.bar,
    required this.stub,
    required this.line,
    required this.over,
  });

  final List<int> days;
  final int budget;
  final int? today;
  final double value;
  final bool rtl;
  final Color bar;
  final Color stub;
  final Color line;
  final Color over;

  @override
  void paint(Canvas canvas, Size size) {
    // The line sits about two thirds up, unless a day needs more room.
    final top = max(budget * 110 / 75, days.fold(1, max).toDouble());
    final slot = size.width / days.length;
    final gap = min(3.0, slot / 4);
    final radius = Radius.circular(min(3, (slot - gap) / 2));
    for (final (i, spent) in days.indexed) {
      final x = (rtl ? days.length - 1 - i : i) * slot;
      final height = spent <= 0
          ? 4.0
          : max(4.0, size.height * spent / top * value);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x + gap / 2, size.height - height, slot - gap, height),
          radius,
        ),
        Paint()
          ..color = spent <= 0
              ? stub
              : today == null && spent > budget
              ? over
              : today == null || i == today
              ? bar
              : bar.withValues(alpha: 0.45),
      );
    }
    if (budget <= 0) return;
    final y = size.height * (1 - budget / top);
    final dash = Paint()
      ..color = line
      ..strokeWidth = 1.5;
    for (var x = 0.0; x < size.width; x += 7) {
      canvas.drawLine(Offset(x, y), Offset(min(x + 4, size.width), y), dash);
    }
  }

  @override
  bool shouldRepaint(_BarsPainter old) =>
      old.days != days ||
      old.budget != budget ||
      old.today != today ||
      old.value != value ||
      old.rtl != rtl ||
      old.bar != bar ||
      old.stub != stub ||
      old.line != line ||
      old.over != over;
}
