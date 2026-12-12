import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/core/format_money.dart';
import 'package:qirsh/domain/money.dart';

/// Wrapped in a left-to-right isolate, so right-to-left text around it can't
/// move the minus sign or the code (docs/design/theme.md, Money text).
String ltr(String s) => '\u2066$s\u2069';

void main() {
  final cases = <(Money, String)>[
    (Money(-1250, 'EGP'), '-EGP 12.50'),
    (Money(39470, 'EGP'), 'EGP 394.70'),
    (Money(5, 'EGP'), 'EGP 0.05'),
    (Money(0, 'EGP'), 'EGP 0.00'),
    (Money(150000000, 'VND'), 'VND 150,000,000'),
    (Money(1234, 'KWD'), 'KWD 1.234'),
    // Past 2^53 a double would round the last digits.
    (Money(9007199254740993, 'USD'), 'USD 90,071,992,547,409.93'),
  ];
  for (final (money, expected) in cases) {
    test('$money shows as $expected', () {
      expect(formatMoney(money, 'en'), ltr(expected));
    });
  }

  test('in Arabic the sign and code stay before the number, left-to-right', () {
    final text = formatMoney(Money(-25000, 'EGP'), 'ar');
    expect(text, startsWith('\u2066'));
    expect(text, endsWith('\u2069'));
    expect(text, contains('-EGP 250.00'));
  });
}
