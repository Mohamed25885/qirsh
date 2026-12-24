import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/core/paddle_ocr.dart';

OcrPage page(List<int> v, int w, int h) =>
    (rgba: Uint8List.sublistView(Uint32List.fromList(v)), w: w, h: h);
List<int> pixels(OcrPage p) => Uint32List.sublistView(p.rgba).toList();
OcrBox box(double w, double h) => (cx: 0, cy: 0, w: w, h: h, cos: 1, sin: 0);

void main() {
  // 1 2 3
  // 4 5 6
  final photo = page([1, 2, 3, 4, 5, 6], 3, 2);

  test('a quarter clockwise, and upside down', () {
    expect(pixels(turned(photo)), [4, 1, 5, 2, 6, 3]);
    expect((turned(photo).w, turned(photo).h), (2, 3));
    expect(pixels(flipped(photo)), [6, 5, 4, 3, 2, 1]);
  });

  test('sideways only when most lines stand on end', () {
    expect(sideways([box(10, 40), box(10, 40), box(40, 10)]), isTrue);
    expect(sideways([box(10, 40), box(40, 10), box(40, 10)]), isFalse);
    expect(sideways([]), isFalse);
  });

  test('two marked areas are two lines, and a speck is none', () {
    const w = 60, h = 40;
    final map = List.filled(w * h, 0.0);
    void mark(int x0, int y0, int width, int height) {
      for (var y = y0; y < y0 + height; y++) {
        for (var x = x0; x < x0 + width; x++) {
          map[y * w + x] = .9;
        }
      }
    }

    mark(5, 5, 40, 4);
    mark(5, 25, 30, 4);
    mark(55, 35, 2, 2);
    final found = findBoxes(map, w, h);
    expect(found, hasLength(2));
    expect(found.first.cx, closeTo(24.5, .01));
    expect(found.first.cy, closeTo(6.5, .01));
    expect(found.first.w, greaterThan(40));
  });

  test('a repeat is one letter, unless a gap parts them', () {
    List<double> step(int c) => [for (var i = 0; i < 3; i++) i == c ? .9 : 0];
    final (text, sure) = decode(
      [
        for (final c in [1, 1, 0, 1, 2]) ...step(c),
      ],
      ['a', 'b'],
    );
    expect(text, 'aab');
    expect(sure, closeTo(.9, .001));
  });

  test('Arabic is put in reading order, numbers kept', () {
    expect(inReadingOrder('ىلامجإلا'), 'الإجمالى');
    expect(inReadingOrder('85.00 ىلامجإلا'), 'الإجمالى85.00 ');
    expect(inReadingOrder('Total 85.00'), 'Total 85.00');
  });
}
