import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/theme.dart';
import 'package:qirsh/core/widgets/qirsh_mark.dart';

/// Records what the painter draws.
class _Recorder implements Canvas {
  final rrects = <(RRect, int)>[];
  final lines = <(Offset, Offset, Paint)>[];
  double _s = 1;
  @override
  void scale(double sx, [double? sy]) => _s = sx;
  @override
  void drawRRect(RRect rrect, Paint paint) => rrects.add((
    RRect.fromLTRBAndCorners(
      rrect.left * _s,
      rrect.top * _s,
      rrect.right * _s,
      rrect.bottom * _s,
      topLeft: rrect.tlRadius * _s,
      topRight: rrect.trRadius * _s,
      bottomLeft: rrect.blRadius * _s,
      bottomRight: rrect.brRadius * _s,
    ),
    paint.color.toARGB32(),
  ));
  @override
  void drawLine(Offset p1, Offset p2, Paint paint) =>
      lines.add((p1 * _s, p2 * _s, paint..strokeWidth *= _s));
  @override
  dynamic noSuchMethod(Invocation invocation) {}
}

void main() {
  test('the geometry: four rounded lines of height 8 and a tail', () {
    final c = _Recorder();
    QirshMarkPainter(QirshMarkTone.dark).paint(c, const Size(100, 100));
    expect(c.rrects.map((r) => r.$1.outerRect).toList(), [
      const Rect.fromLTWH(34, 27, 28, 8),
      const Rect.fromLTWH(22, 39, 52, 8),
      const Rect.fromLTWH(19, 51, 58, 8),
      const Rect.fromLTWH(24, 63, 48, 8),
    ]);
    expect(c.rrects.every((r) => r.$1.blRadius.x == 4), isTrue);
    expect(c.lines.single.$1, const Offset(60, 70));
    expect(c.lines.single.$2, const Offset(76, 84));
    expect(c.lines.single.$3.strokeWidth, 8);
    expect(c.lines.single.$3.strokeCap, StrokeCap.round);
  });

  test('it scales with the size', () {
    final c = _Recorder();
    QirshMarkPainter(QirshMarkTone.dark).paint(c, const Size(200, 200));
    expect(c.rrects.first.$1.outerRect, const Rect.fromLTWH(68, 54, 56, 16));
    expect(c.lines.single.$3.strokeWidth, 16);
  });

  test('colours: dark and light, the middle line apart', () {
    for (final (tone, line, middle) in [
      (QirshMarkTone.dark, QirshColours.lightBlue, QirshColours.textOnDark),
      (QirshMarkTone.light, QirshColours.navy06, QirshColours.navy04),
    ]) {
      final c = _Recorder();
      QirshMarkPainter(tone).paint(c, const Size(100, 100));
      expect(c.rrects.map((r) => r.$2).toList(), [
        for (final x in [line, line, middle, line]) x.toARGB32(),
      ]);
      expect(c.lines.single.$3.color.toARGB32(), line.toARGB32());
    }
  });

  test('a line growing from the start: left in LTR, right in RTL', () {
    for (final (dir, left) in [
      (TextDirection.ltr, 34.0),
      (TextDirection.rtl, 34.0 + 14),
    ]) {
      final c = _Recorder();
      QirshMarkPainter(
        QirshMarkTone.dark,
        lines: const [0.5, 0, 0, 0],
        tail: 0,
        textDirection: dir,
      ).paint(c, const Size(100, 100));
      // Only the first line shows, half drawn; the others and the tail wait.
      expect(c.rrects, hasLength(1));
      expect(c.rrects.single.$1.outerRect, Rect.fromLTWH(left, 27, 14, 8));
      expect(c.lines, isEmpty);
    }
  });

  testWidgets('QirshMark follows the theme and sizes its box', (tester) async {
    for (final b in Brightness.values) {
      final theme = qirshTheme(b);
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Center(
            child: RepaintBoundary(
              key: const Key('golden'),
              child: ColoredBox(
                color: theme.colorScheme.surface,
                child: const QirshMark(size: 200),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(QirshMark)), const Size(200, 200));
      await expectLater(
        find.byKey(const Key('golden')),
        matchesGoldenFile('goldens/qirsh_mark_${b.name}.png'),
      );
    }
  });
}
