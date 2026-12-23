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

  group('bankMessageFromLink', () {
    String? read(String link) => bankMessageFromLink(Uri.parse(link));

    test('reads its own link only, whole', () {
      expect(read('qirsh://bank?text=Paid%2B%26%25%0AEGP%205'), 'Paid+&%\nEGP 5');
      expect(read('qirsh://bank?text=${'a' * 900}'), 'a' * 900);
      for (final link in [
        'qirsh://import?text=a',
        'qirsh://bank',
        'qirsh://bank?text=a&text=b',
        'qirsh://bank?text=a&x=1',
        'qirsh://bank/extra?text=a',
        'qirsh://bank?text=%FF%FE',
        'qirsh://bank?text=${'a' * 100000}',
      ]) {
        expect(read(link), isNull, reason: link);
      }
      expect(importTextFromLink(Uri.parse('qirsh://bank?text=a')), isNull);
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
