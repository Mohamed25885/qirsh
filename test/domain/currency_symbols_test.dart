import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/domain/currency_symbols.dart';

void main() {
  test('common currencies have a symbol', () {
    expect(currencySymbol('USD'), r'$');
    expect(currencySymbol('EUR'), '€');
    expect(currencySymbol('GBP'), '£');
  });

  test('others fall back to null, and a symbol equal to the code is null', () {
    expect(currencySymbol('XOF'), isNull);
    expect(currencySymbol('EGP'), isNull);
    for (final code in currencySymbols.keys) {
      expect(currencySymbols[code], isNot(code));
    }
  });
}
