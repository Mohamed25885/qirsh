import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/domain/import_link.dart';

void main() {
  group('importTextFromLink', () {
    String? read(String link) => importTextFromLink(Uri.parse(link));

    test('reads the text parameter, decoded', () {
      expect(read('qirsh://import?text=150k%20pho%20cash'), '150k pho cash');
      expect(read('qirsh://import?text=150k+pho'), '150k pho');
      expect(read('qirsh://import/?text=85%20coffee'), '85 coffee');
      expect(read('QIRSH://IMPORT?text=85%20coffee'), '85 coffee');
      expect(
        read('qirsh://import?text=${Uri.encodeQueryComponent('٨٥ قهوة كاش')}'),
        '٨٥ قهوة كاش',
      );
    });

    test('turns newlines into spaces and trims', () {
      expect(read('qirsh://import?text=%20%20a%0Ab%0D%0Ac%20'), 'a b c');
    });

    test('refuses anything that is not exactly one text parameter', () {
      for (final link in [
        'qirsh://import',
        'qirsh://import?',
        'qirsh://import?text=',
        'qirsh://import?text=%20%20',
        'qirsh://import?text=a&text=b',
        'qirsh://import?text=a&x=1',
        'qirsh://import?x=a',
        'qirsh://import?TEXT=a',
        'qirsh://other?text=a',
        'qirsh://import/extra?text=a',
        'qirsh://import@evil?text=a',
        'qirsh://import:99?text=a',
        'qirsh:import?text=a',
        'qirsh:///import?text=a',
        'https://import?text=a',
        'http://example.com/import?text=a',
        'qirsh://import#text=a',
      ]) {
        expect(read(link), isNull, reason: link);
      }
    });

    test('never throws on a bad percent escape', () {
      // Uri.parse reads a stray % as the character itself; the parser then
      // finds nothing to read in it.
      expect(read('qirsh://import?text=%'), '%');
      expect(read('qirsh://import?text=%zz'), '%zz');
      // Bytes that are not UTF-8 are not text.
      expect(read('qirsh://import?text=%FF%FE'), isNull);
      expect(() => read('qirsh://import?text=%E0%A4%A'), returnsNormally);
    });

    test('refuses control characters and too much text', () {
      expect(read('qirsh://import?text=a%00b'), isNull);
      expect(read('qirsh://import?text=a%1Bb'), isNull);
      expect(read('qirsh://import?text=a%7Fb'), isNull);
      expect(read('qirsh://import?text=${'a' * maxImportText}'), isNotNull);
      expect(read('qirsh://import?text=${'a' * (maxImportText + 1)}'), isNull);
      expect(read('qirsh://import?text=${'a' * 100000}'), isNull);
    });
  });

  group('receiptPhotoFromLink', () {
    List<int>? read(String link) => receiptPhotoFromLink(Uri.parse(link));

    test('reads the photo, with or without the padding', () {
      expect(read('qirsh://receipt?photo=-_8B'), [0xfb, 0xff, 1]);
      expect(read('qirsh://receipt?photo=AQ'), [1]);
      expect(read('qirsh://receipt?photo=AQ%3D%3D'), [1]);
    });

    test('refuses anything that is not exactly one photo', () {
      for (final link in [
        'qirsh://receipt',
        'qirsh://receipt?photo=',
        'qirsh://receipt?photo=a*b',
        'qirsh://receipt?photo=AQ&photo=AQ',
        'qirsh://receipt?photo=AQ&x=1',
        'qirsh://receipt/extra?photo=AQ',
        'qirsh://import?photo=AQ',
        'https://receipt?photo=AQ',
        'qirsh://receipt?photo=%FF',
        'qirsh://receipt?photo=${'A' * (maxPhotoLink + 1)}',
      ]) {
        expect(
          read(link),
          isNull,
          reason: link.substring(0, link.length.clamp(0, 60)),
        );
      }
    });
  });

  group('cleanImportText', () {
    test('is the same check for shared and pasted text', () {
      expect(cleanImportText('  85 coffee \n'), '85 coffee');
      expect(cleanImportText(''), isNull);
      expect(cleanImportText(' \n '), isNull);
      expect(cleanImportText('a\u0000b'), isNull);
      expect(cleanImportText('a' * (maxImportText + 1)), isNull);
      expect(cleanImportText('a' * maxImportText), 'a' * maxImportText);
    });
  });
}
