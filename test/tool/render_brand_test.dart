// Renders the launcher icon and splash PNGs from QirshMark's own painter, so
// icon, splash and in-app mark share one geometry (ADR 0029). Not part of the
// normal run; it rewrites files in assets/brand/:
//
//   fvm flutter test test/tool/render_brand_test.dart --dart-define=BRAND=true
//
// then `dart run flutter_launcher_icons` and `dart run flutter_native_splash:create`.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/core/theme.dart';
import 'package:qirsh/core/widgets/qirsh_mark.dart';

const _on = bool.fromEnvironment('BRAND');

/// Draws [draw] on a [px] square canvas and writes it as assets/brand/[name].
Future<void> _png(String name, int px, void Function(Canvas) draw) async {
  final recorder = ui.PictureRecorder();
  draw(Canvas(recorder));
  final image = await recorder.endRecording().toImage(px, px);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  File('assets/brand/$name').writeAsBytesSync(bytes!.buffer.asUint8List());
}

/// The mark, its 100 box [unit] pixels per unit, with the middle of what it
/// covers on ([cx], [cy]).
void _mark(Canvas c, QirshMarkTone tone, double unit, double cx, double cy) {
  final centre = QirshMarkPainter.bounds.center;
  c.translate(cx - centre.dx * unit, cy - centre.dy * unit);
  QirshMarkPainter(tone).paint(c, Size.square(100 * unit));
}

void main() {
  if (!_on) return;

  testWidgets('render the brand PNGs', (tester) async {
    await tester.runAsync(() async {
      // iOS: a full-bleed opaque square, the system rounds it. The mark sits
      // as in ledger_q_app_icon.svg (unit 10.24 on 1024).
      await _png('app_icon_ios_1024.png', 1024, (c) {
        c.drawRect(
          const Rect.fromLTWH(0, 0, 1024, 1024),
          Paint()..color = QirshColours.navy06,
        );
        QirshMarkPainter(QirshMarkTone.dark).paint(c, const Size(1024, 1024));
      });
      // Android before 8.0, which has no adaptive icon: the squircle, rx 23.
      await _png('app_icon_1024.png', 1024, (c) {
        c.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(0, 0, 1024, 1024),
            const Radius.circular(235.52),
          ),
          Paint()..color = QirshColours.navy06,
        );
        QirshMarkPainter(QirshMarkTone.dark).paint(c, const Size(1024, 1024));
      });
      // Adaptive layers. flutter_launcher_icons insets them 16% on each side
      // (68% of the 108 dp canvas), so the image here is that inner square:
      // the mark lands at translate(23.31 18.35) scale(0.62) on the canvas,
      // as in ledger_q_adaptive_foreground.svg, inside the 66 dp safe zone.
      const inset = 108 * 0.16;
      const inner = 108 * 0.68;
      for (final (name, tone) in [
        ('adaptive_foreground_432.png', QirshMarkTone.dark),
        ('adaptive_monochrome_432.png', QirshMarkTone.mono),
      ]) {
        await _png(name, 432, (c) {
          const k = 432 / inner; // px per canvas dp
          c.translate((23.31 - inset) * k, (18.35 - inset) * k);
          QirshMarkPainter(tone).paint(c, const Size.square(100 * 0.62 * k));
        });
      }
      for (final (name, tone) in [
        ('dark', QirshMarkTone.dark),
        ('light', QirshMarkTone.light),
      ]) {
        // The native splash image: 160 dp at 4x, the mark's middle on the
        // middle of the image, which is the middle of the screen.
        await _png(
          'splash_mark_$name.png',
          640,
          (c) => _mark(c, tone, 6.4, 320, 320),
        );
        // Android 12 draws the image in a circle two thirds of its width
        // (640 of 960): the mark is 366 px wide, well inside.
        await _png(
          'splash_android12_$name.png',
          960,
          (c) => _mark(c, tone, 6, 480, 480),
        );
      }
    });
  });
}
