import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/domain/currency_symbols.dart';
import 'package:qirsh/domain/money.dart';

void main() {
  test('every currency has a symbol that is not just its code (#180)', () {
    expect(currencySymbols.keys.toSet(), Money.currencies.toSet());
    for (final MapEntry(key: code, value: symbol) in currencySymbols.entries) {
      expect(symbol.trim(), isNotEmpty, reason: code);
      expect(symbol, isNot(code));
    }
    expect(currencySymbols['USD'], r'$');
    expect(currencySymbols['EGP'], 'E£');
  });
}
