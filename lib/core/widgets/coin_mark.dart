import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// The 88 round mark on top of Welcome and Lock Qirsh. With no [icon] it is
/// the Qirsh coin (the canvas's circle with a dollar stroke, white on
/// navy-06 in both themes); with one, a quiet circle holding that icon.
class CoinMark extends StatelessWidget {
  const CoinMark({super.key, this.icon});

  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final coin = icon == null;
    return Center(
      child: Container(
        width: 88,
        height: 88,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: coin ? QirshColours.navy06 : scheme.secondaryContainer,
        ),
        alignment: Alignment.center,
        child: coin
            ? const CustomPaint(size: Size.square(44), painter: _CoinPainter())
            : Icon(icon, size: 44, color: scheme.primary),
      ),
    );
  }
}

/// The canvas glyph: a 24 box scaled to 44, stroked 1.6, round ends.
class _CoinPainter extends CustomPainter {
  const _CoinPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24;
    canvas.scale(scale);
    final path = Path()
      ..addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 10))
      ..moveTo(12, 6)
      ..lineTo(12, 18)
      ..moveTo(9, 9)
      ..lineTo(13.5, 9)
      ..arcTo(
        Rect.fromCircle(center: const Offset(13.5, 11), radius: 2),
        -1.5707963267948966,
        3.141592653589793,
        false,
      )
      ..lineTo(9.5, 13)
      ..arcTo(
        Rect.fromCircle(center: const Offset(9.5, 15), radius: 2),
        -1.5707963267948966,
        -3.141592653589793,
        false,
      )
      ..lineTo(15, 17);
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_CoinPainter old) => false;
}
