import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Which colours the mark wears (docs/design/theme.md, "Brand").
enum QirshMarkTone {
  /// Light-blue lines, a near-white middle line: on navy.
  dark,

  /// Navy lines, a navy-04 middle line: on light surfaces.
  light,

  /// One colour, for the Android themed-icon layer; it is only the shape.
  mono,
}

/// The Ledger Q (ADR 0030): four rounded lines like a ledger page and a tail.
/// Drawn on a 100 x 100 box scaled to [size], no image, so the app icon, the
/// splash and the small top logo share one geometry. Never a Category icon,
/// never inside a list.
class QirshMark extends StatelessWidget {
  const QirshMark({
    super.key,
    this.size = 100,
    this.tone,
    this.lines = const [1, 1, 1, 1],
    this.tail = 1,
  });

  /// The side of the 100 box, in logical pixels.
  final double size;

  /// Null follows the theme: [QirshMarkTone.dark] on dark, light on light.
  final QirshMarkTone? tone;

  /// How much of each line is drawn, 0 to 1, from the start side. The splash
  /// animates these; everywhere else the mark is whole.
  final List<double> lines;

  /// How much of the tail is drawn, 0 to 1.
  final double tail;

  @override
  Widget build(BuildContext context) {
    final t =
        tone ??
        (Theme.of(context).brightness == Brightness.dark
            ? QirshMarkTone.dark
            : QirshMarkTone.light);
    return Semantics(
      label: 'Qirsh',
      image: true,
      child: ExcludeSemantics(
        child: CustomPaint(
          size: Size.square(size),
          painter: QirshMarkPainter(
            t,
            lines: lines,
            tail: tail,
            textDirection: Directionality.of(context),
          ),
        ),
      ),
    );
  }
}

class QirshMarkPainter extends CustomPainter {
  const QirshMarkPainter(
    this.tone, {
    this.lines = const [1, 1, 1, 1],
    this.tail = 1,
    this.textDirection = TextDirection.ltr,
  });

  final QirshMarkTone tone;
  final List<double> lines;
  final double tail;
  final TextDirection textDirection;

  /// The four lines on the 100 box: (x, y, width), all 8 high, radius 4.
  static const lineBoxes = [
    Rect.fromLTWH(34, 27, 28, 8),
    Rect.fromLTWH(22, 39, 52, 8),
    Rect.fromLTWH(19, 51, 58, 8), // the middle line
    Rect.fromLTWH(24, 63, 48, 8),
  ];
  static const middle = 2;
  static const tailFrom = Offset(60, 70);
  static const tailTo = Offset(76, 84);
  static const strokeWidth = 8.0;

  /// What the mark covers on the 100 box (the tail's round cap included). Its
  /// centre is where the splash puts the mark on the screen's centre.
  static const bounds = Rect.fromLTRB(19, 27, 80, 88);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    canvas.save();
    canvas.scale(s);
    final (line, mid) = switch (tone) {
      QirshMarkTone.dark => (QirshColours.lightBlue, QirshColours.textOnDark),
      QirshMarkTone.light => (QirshColours.navy06, QirshColours.navy04),
      QirshMarkTone.mono => (Colors.black, Colors.black),
    };
    for (var i = 0; i < lineBoxes.length; i++) {
      final p = i < lines.length ? lines[i].clamp(0.0, 1.0) : 1.0;
      if (p <= 0) continue;
      final box = lineBoxes[i];
      final w = box.width * p;
      // Grows from the start side: the left edge, or the right in Arabic.
      final left = textDirection == TextDirection.rtl
          ? box.right - w
          : box.left;
      final r = Radius.circular(w < 8 ? w / 2 : 4);
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(left, box.top, w, 8), r),
        Paint()..color = i == middle ? mid : line,
      );
    }
    final t = tail.clamp(0.0, 1.0);
    if (t > 0) {
      canvas.drawLine(
        tailFrom,
        Offset.lerp(tailFrom, tailTo, t)!,
        Paint()
          ..color = line
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(QirshMarkPainter old) =>
      old.tone != tone ||
      old.tail != tail ||
      old.textDirection != textDirection ||
      !_same(old.lines, lines);

  static bool _same(List<double> a, List<double> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
