import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/core/currency_names.dart';

void main() {
  test('common currencies have an English and an Arabic name, others none', () {
    expect(currencyName('EGP', 'en'), 'Egyptian Pound');
    expect(currencyName('EGP', 'ar'), 'جنيه مصري');
    for (final code in ['EGP', 'USD', 'EUR', 'SAR', 'AED']) {
      expect(currencyName(code, 'en'), isNotNull);
    }
    expect(currencyName('XOF', 'en'), isNull);
  });
}
