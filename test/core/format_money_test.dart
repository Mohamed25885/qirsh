import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/core/format_money.dart';
import 'package:qirsh/domain/money.dart';

void main() {
  final cases = <(Money, String)>[
    (Money(-1250, 'EGP'), '-12.50 EGP'),
    (Money(5, 'EGP'), '0.05 EGP'),
    (Money(0, 'EGP'), '0.00 EGP'),
    (Money(150000000, 'VND'), '150,000,000 VND'),
    (Money(1234, 'KWD'), '1.234 KWD'),
    // Past 2^53 a double would round the last digits.
    (Money(9007199254740993, 'USD'), '90,071,992,547,409.93 USD'),
  ];
  for (final (money, expected) in cases) {
    test('$money shows as $expected', () {
      expect(formatMoney(money, 'en'), expected);
    });
  }
}
