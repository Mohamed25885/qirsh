import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/number_marks.dart';

void main() {
  group('Money.tryParse reads what the user typed into minor units', () {
    final cases = <(String, String, int?)>[
      ('12.5', 'EGP', 1250),
      ('12.50', 'EGP', 1250),
      ('12', 'EGP', 1200),
      ('0.01', 'USD', 1),
      (' 7 ', 'USD', 700),
      ('150000', 'VND', 150000), // VND has no minor unit
      ('1.234', 'KWD', 1234), // KWD has three decimals
      ('١٢.٥', 'EGP', 1250), // Arabic-Indic digits
      ('١٢٫٥', 'EGP', 1250), // Arabic decimal mark, as Arabic keypads type it
      ('١٬٠٠٠', 'KWD', 1000000), // Arabic thousands mark
      // A comma only ever groups thousands; "." is the only decimal point.
      ('1,000', 'EGP', 100000),
      ('1,000', 'KWD', 1000000),
      ('1,000.50', 'EGP', 100050),
      ('12,345,678', 'JPY', 12345678),
      ('12,5', 'EGP', null),
      ('1,00', 'EGP', null),
      ('1,0000', 'EGP', null),
      ('1000,000', 'EGP', null),
      (',100', 'EGP', null),
      ('1,000,', 'EGP', null),
      ('1.000,5', 'EGP', null),
      // Too big for an integer: refused, not a crash.
      ('99999999999999999999', 'EGP', null),
      ('92233720368547758.08', 'EGP', null),
      ('92233720368547758.07', 'EGP', 9223372036854775807),
      ('12.345', 'EGP', null), // more decimals than the currency has
      ('1.5', 'VND', null),
      ('0', 'EGP', null), // an amount must be positive
      ('-3', 'EGP', null),
      ('', 'EGP', null),
      ('abc', 'EGP', null),
      ('1.2.3', 'EGP', null),
    ];
    for (final (input, currency, expected) in cases) {
      test('"$input" $currency -> $expected', () {
        final money = Money.tryParse(input, currency);
        expect(money?.minorUnits, expected);
        if (expected != null) expect(money!.currency, currency);
      });
    }
  });

  group('Default follows each currency\'s own habit', () {
    test('"1.000" is one thousand in EUR and invalid or one in EGP', () {
      expect(Money.tryParse('1.000', 'EUR')?.minorUnits, 100000);
      expect(Money.tryParse('1.000,50', 'EUR')?.minorUnits, 100050);
      expect(Money.tryParse('1,000', 'EUR'), isNull);
      expect(Money.tryParse('1.000', 'EGP'), isNull);
      expect(Money.tryParse('1.000', 'KWD')?.minorUnits, 1000);
      expect(Money.tryParse('1.000', 'VND')?.minorUnits, 1000);
    });

    test('every listed currency is dot style, the rest comma', () {
      for (final c in 'EUR IDR VND TRY BRL ARS CLP COP DKK'.split(' ')) {
        expect(NumberMarks.standard.resolve(c), NumberMarks.dot, reason: c);
      }
      for (final c in ['EGP', 'USD', 'GBP', 'JPY', 'KWD']) {
        expect(NumberMarks.standard.resolve(c), NumberMarks.standard);
      }
    });

    test('"," forces comma style on EUR, "." forces dot style on EGP', () {
      const comma = NumberMarks.comma, dot = NumberMarks.dot;
      expect(
        Money.tryParse('1,000.50', 'EUR', marks: comma)?.minorUnits,
        100050,
      );
      expect(Money.tryParse('1.000', 'EUR', marks: comma), isNull);
      expect(Money.tryParse('1.000,50', 'EGP', marks: dot)?.minorUnits, 100050);
      expect(Money.tryParse('1.000', 'EGP', marks: dot)?.minorUnits, 100000);
    });

    test('the Arabic marks work in a dot-style currency too', () {
      expect(Money.tryParse('١٫٥', 'EUR')?.minorUnits, 150);
      expect(Money.tryParse('١٬٠٠٠', 'EUR')?.minorUnits, 100000);
    });
  });

  group('Money.tryParse follows the Number format', () {
    final cases = <(String, String, NumberMarks, int?)>[
      // "1.000" is the ambiguity: one thousand only under the dot format.
      ('1.000', 'EGP', NumberMarks.standard, null),
      ('1.000', 'EGP', NumberMarks.comma, null),
      ('1.000', 'EGP', NumberMarks.dot, 100000),
      ('1.000', 'KWD', NumberMarks.standard, 1000),
      ('1.000', 'KWD', NumberMarks.comma, 1000),
      ('1.000', 'KWD', NumberMarks.dot, 1000000),
      ('1,000', 'EGP', NumberMarks.standard, 100000),
      ('1,000', 'EGP', NumberMarks.comma, 100000),
      ('1,000', 'EGP', NumberMarks.dot, null),
      ('1.000,50', 'EGP', NumberMarks.dot, 100050),
      ('1,000.50', 'EGP', NumberMarks.comma, 100050),
      ('1.000,50', 'EGP', NumberMarks.standard, null),
      ('1,000.50', 'EGP', NumberMarks.dot, null),
      ('12,5', 'EGP', NumberMarks.dot, 1250),
      ('12.5', 'EGP', NumberMarks.dot, null),
      ('12.345.678', 'VND', NumberMarks.dot, 12345678),
      // The Arabic marks mean the same under every format.
      ('١٫٥', 'EGP', NumberMarks.dot, 150),
      ('١٫٥', 'EGP', NumberMarks.standard, 150),
      ('١٬٠٠٠', 'EGP', NumberMarks.dot, 100000),
      ('١٬٠٠٠٫٥٠', 'EGP', NumberMarks.dot, 100050),
      ('١٬٠٠٠٫٥٠', 'EGP', NumberMarks.comma, 100050),
    ];
    for (final (input, currency, marks, expected) in cases) {
      test('"$input" $currency under ${marks.name} -> $expected', () {
        expect(
          Money.tryParse(input, currency, marks: marks)?.minorUnits,
          expected,
        );
      });
    }
  });

  test('a currency outside ISO 4217 is rejected', () {
    expect(() => Money(100, 'XYZ'), throwsArgumentError);
    expect(Money.tryParse('1', 'XYZ'), isNull);
  });

  test('negating money flips the sign and keeps the currency', () {
    expect(-Money(1250, 'EGP'), Money(-1250, 'EGP'));
  });

  test('decimal places follow ISO 4217', () {
    expect(Money.decimalsOf('EGP'), 2);
    expect(Money.decimalsOf('JPY'), 0);
    expect(Money.decimalsOf('BHD'), 3);
  });
}
