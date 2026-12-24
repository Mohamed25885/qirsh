import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';

import '../domain/ocr.dart';

/// PP-OCRv5 mobile on ONNX Runtime (ADR 0062): one model finds the lines, and
/// two read them, for Latin and for Arabic. The only file that touches the
/// plugin. The numbers in it are the ones the tests on real receipts used
/// (docs/research/0003): change them only with a new test.
class PaddleOcr implements OcrEngine {
  const PaddleOcr();

  /// The version is in the files' names: the plugin keeps its own copy of a
  /// model by name, and would go on using an older one.
  static const _files = 'assets/ocr/ppocrv5_';

  /// The photo's long side is brought down to this many pixels.
  static const _side = 1600;

  @override
  Future<List<List<OcrLine>>> read(Uint8List photo) async {
    final ort = OnnxRuntime();
    final options = OrtSessionOptions(intraOpNumThreads: 4);
    final open = <OrtSession>[];
    Future<OrtSession> load(String name) async {
      final session = await ort.createSessionFromAsset(
        '$_files$name.onnx',
        options: options,
      );
      open.add(session);
      return session;
    }

    try {
      var page = await _decode(photo);
      final finder = await load('det');
      var boxes = await _find(finder, page);
      final readers = [
        for (final alphabet in ['la', 'ar'])
          (
            session: await load('rec_$alphabet'),
            letters: (await rootBundle.loadString(
              '${_files}dict_$alphabet.txt',
            )).split('\n'),
          ),
      ];
      if (sideways(boxes)) {
        page = await _inIsolate(page, turned);
        boxes = await _find(finder, page);
        // Upright or upside down: the way its widest lines read better.
        final widest = ([
          ...boxes,
        ]..sort((a, b) => b.w.compareTo(a.w))).take(8).toList();
        final upside = await _inIsolate(page, flipped);
        var up = 0.0, down = 0.0;
        for (final r in readers) {
          up = max(up, _confidence(await _readLines(r, page, widest)));
          down = max(
            down,
            _confidence(
              await _readLines(r, upside, [
                for (final b in widest) flippedBox(b, page),
              ]),
            ),
          );
        }
        if (down > up) {
          boxes = [for (final b in boxes) flippedBox(b, page)];
          page = upside;
        }
      }
      return [
        for (final r in readers)
          [
            for (final (i, (text, sure)) in (await _readLines(
              r,
              page,
              boxes,
            )).indexed)
              if (sure >= .5 && text.trim().isNotEmpty)
                (
                  x: boxes[i].cx,
                  y: boxes[i].cy,
                  width: boxes[i].w,
                  height: boxes[i].h,
                  slope: boxes[i].sin / boxes[i].cos,
                  text: inReadingOrder(text),
                ),
          ],
      ];
    } finally {
      await _release([for (final s in open) s.close]);
    }
  }

  static double _confidence(List<(String, double)> lines) =>
      lines.fold(0.0, (sum, l) => sum + l.$2);

  static Future<OcrPage> _decode(Uint8List photo) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(photo);
    final source = await ui.ImageDescriptor.encoded(buffer);
    final k = min(1.0, _side / max(source.width, source.height));
    // The finder wants sides of whole steps of 32.
    int fit(int side) => max(32, (side * k / 32).round() * 32);
    final codec = await source.instantiateCodec(
      targetWidth: fit(source.width),
      targetHeight: fit(source.height),
    );
    final image = (await codec.getNextFrame()).image;
    final pixels = (await image.toByteData())!.buffer.asUint8List();
    final page = (rgba: pixels, w: image.width, h: image.height);
    image.dispose();
    codec.dispose();
    source.dispose();
    buffer.dispose();
    return page;
  }

  static Future<OcrPage> _inIsolate(
    OcrPage page,
    OcrPage Function(OcrPage) turn,
  ) => Isolate.run(() => turn(page));

  static Future<List<OcrBox>> _find(OrtSession finder, OcrPage page) async {
    final input = await Isolate.run(() => _planes(page));
    final map = await _run(finder, input, [1, 3, page.h, page.w]);
    final (w, h) = (page.w, page.h);
    return Isolate.run(() => findBoxes(map, w, h));
  }

  static Future<List<(String, double)>> _readLines(
    ({OrtSession session, List<String> letters}) reader,
    OcrPage page,
    List<OcrBox> boxes,
  ) async {
    final cuts = await Isolate.run(() => [for (final b in boxes) cut(page, b)]);
    return [
      for (final (data, width) in cuts)
        decode(
          await _run(reader.session, data, [1, 3, 48, width]),
          reader.letters,
        ),
    ];
  }

  static Future<Float32List> _run(
    OrtSession session,
    Float32List data,
    List<int> shape,
  ) async {
    final input = await OrtValue.fromList(data, shape);
    var output = const <String, OrtValue>{};
    try {
      output = await session.run({session.inputNames.first: input});
      final flat = await output.values.first.asFlattenedList();
      // Android and iOS hand it over ready made.
      return flat is Float32List
          ? flat
          : Float32List.fromList([for (final v in flat) (v as num).toDouble()]);
    } finally {
      await _release([input.dispose, for (final v in output.values) v.dispose]);
    }
  }

  /// One that can't be let go of must not keep the others, nor hide what went
  /// wrong before it.
  static Future<void> _release(List<Future<void> Function()> all) async {
    for (final free in all) {
      try {
        await free();
      } on Object catch (e) {
        debugPrint('Letting go of the OCR failed: ${e.runtimeType}');
      }
    }
  }
}

/// A photo as plain pixels, 4 bytes each.
typedef OcrPage = ({Uint8List rgba, int w, int h});

/// A text line: its centre, its size along and across the text, and its angle.
typedef OcrBox = ({
  double cx,
  double cy,
  double w,
  double h,
  double cos,
  double sin,
});

/// Colours as the models want them: blue, green and red apart, from -1 to 1.
Float32List _planes(OcrPage p) {
  final n = p.w * p.h, out = Float32List(3 * n);
  for (var i = 0; i < n; i++) {
    for (var c = 0; c < 3; c++) {
      out[c * n + i] = p.rgba[i * 4 + 2 - c] / 127.5 - 1;
    }
  }
  return out;
}

/// The connected areas of the finder's [map], each as a leaning box, grown
/// because the finder marks only the middle of a line.
List<OcrBox> findBoxes(List<double> map, int w, int h) {
  final seen = Uint8List(w * h), out = <OcrBox>[], stack = <int>[];
  for (var start = 0; start < w * h; start++) {
    if (seen[start] == 1 || map[start] < .3) continue;
    final area = <int>[];
    var sum = 0.0, mx = 0.0, my = 0.0;
    stack.add(start);
    seen[start] = 1;
    while (stack.isNotEmpty) {
      final p = stack.removeLast(), x = p % w, y = p ~/ w;
      area.add(p);
      sum += map[p];
      mx += x;
      my += y;
      for (var ny = max(0, y - 1); ny <= min(h - 1, y + 1); ny++) {
        for (var nx = max(0, x - 1); nx <= min(w - 1, x + 1); nx++) {
          final q = ny * w + nx;
          if (seen[q] == 1 || map[q] < .3) continue;
          seen[q] = 1;
          stack.add(q);
        }
      }
    }
    if (area.length < 12 || sum / area.length < .5) continue;
    mx /= area.length;
    my /= area.length;
    var xx = 0.0, yy = 0.0, xy = 0.0;
    for (final p in area) {
      final dx = p % w - mx, dy = p ~/ w - my;
      xx += dx * dx;
      yy += dy * dy;
      xy += dx * dy;
    }
    // The long side's angle; a short blob has no clear one, so it stays level.
    var angle = .5 * atan2(2 * xy, xx - yy);
    if (max(xx, yy) < 3 * min(xx, yy) || angle.abs() > .6) angle = 0;
    final c = cos(angle), s = sin(angle);
    var u0 = double.infinity, u1 = -u0, v0 = u0, v1 = -u0;
    for (final p in area) {
      final dx = p % w - mx, dy = p ~/ w - my;
      final u = dx * c + dy * s, v = dy * c - dx * s;
      u0 = min(u0, u);
      u1 = max(u1, u);
      v0 = min(v0, v);
      v1 = max(v1, v);
    }
    final bw = u1 - u0 + 1, bh = v1 - v0 + 1;
    final grow = bw * bh * 1.6 / (2 * (bw + bh));
    final u = (u0 + u1) / 2, v = (v0 + v1) / 2;
    out.add((
      cx: mx + u * c - v * s,
      cy: my + u * s + v * c,
      w: bw + 2 * grow,
      h: bh + 2 * grow,
      cos: c,
      sin: s,
    ));
  }
  return out;
}

/// The line in [b], levelled and scaled to 48 high, and its width.
(Float32List, int) cut(OcrPage page, OcrBox b) {
  final OcrPage(:rgba, :w, :h) = page;
  final width = max(48, (48 * b.w / b.h).round());
  final out = Float32List(3 * 48 * width);
  for (var y = 0; y < 48; y++) {
    final v = ((y + .5) / 48 - .5) * b.h;
    for (var x = 0; x < width; x++) {
      final u = ((x + .5) / width - .5) * b.w;
      final sx = (b.cx + u * b.cos - v * b.sin).clamp(0.0, w - 1.001);
      final sy = (b.cy + u * b.sin + v * b.cos).clamp(0.0, h - 1.001);
      final x0 = sx.toInt(), y0 = sy.toInt();
      final fx = sx - x0, fy = sy - y0, at = (y0 * w + x0) * 4;
      for (var c = 0; c < 3; c++) {
        final i = at + 2 - c;
        final top = rgba[i] * (1 - fx) + rgba[i + 4] * fx;
        final bottom = rgba[i + w * 4] * (1 - fx) + rgba[i + w * 4 + 4] * fx;
        out[(c * 48 + y) * width + x] =
            (top * (1 - fy) + bottom * fy) / 127.5 - 1;
      }
    }
  }
  return (out, width);
}

/// The photo turned a quarter clockwise.
OcrPage turned(OcrPage p) {
  final from = Uint32List.sublistView(p.rgba), to = Uint32List(p.w * p.h);
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      to[x * p.h + p.h - 1 - y] = from[y * p.w + x];
    }
  }
  return (rgba: Uint8List.sublistView(to), w: p.h, h: p.w);
}

/// The photo upside down.
OcrPage flipped(OcrPage p) => (
  rgba: Uint8List.sublistView(
    Uint32List.fromList(Uint32List.sublistView(p.rgba).reversed.toList()),
  ),
  w: p.w,
  h: p.h,
);

/// Where [b] is once its [page] is upside down.
OcrBox flippedBox(OcrBox b, OcrPage page) => (
  cx: page.w - 1 - b.cx,
  cy: page.h - 1 - b.cy,
  w: b.w,
  h: b.h,
  cos: b.cos,
  sin: b.sin,
);

/// Whether most lines stand on end, so the photo was taken sideways.
bool sideways(List<OcrBox> boxes) =>
    boxes.where((b) => b.h > 1.5 * b.w).length * 2 > boxes.length;

/// The text in a reader's answer, and how sure it is. For each step along the
/// line it scores every letter; 0 is "no letter", and a repeat is the same one.
(String, double) decode(List<double> scores, List<String> letters) {
  final text = StringBuffer(), classes = letters.length + 1;
  var last = 0, sum = 0.0, n = 0;
  for (var at = 0; at + classes <= scores.length; at += classes) {
    var best = 0;
    for (var c = 1; c < classes; c++) {
      if (scores[at + c] > scores[at + best]) best = c;
    }
    if (best != 0 && best != last) {
      text.write(letters[best - 1]);
      sum += scores[at + best];
      n++;
    }
    last = best;
  }
  return ('$text', n == 0 ? 0 : sum / n);
}

final _arabicLetter = RegExp('[\u0621-\u064a]');
final _keepsOrder = RegExp(
  r'[a-zA-Z\u00c0-\u024f0-9\u0660-\u0669\u066b\u066c :*.,/%+-]+|[^]',
  unicode: true,
);

/// The Arabic reader writes letters in the order they are seen, left to right.
/// This puts them in reading order; numbers and Latin words keep theirs.
String inReadingOrder(String text) => _arabicLetter.hasMatch(text)
    ? _keepsOrder.allMatches(text).map((m) => m[0]!).toList().reversed.join()
    : text;
