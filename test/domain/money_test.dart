import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/domain/money.dart';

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
      ('١٢٫٥', 'EGP', 1250), // Arabic-Indic digits and Arabic decimal separator
      ('12,5', 'EGP', 1250), // comma as decimal separator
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
