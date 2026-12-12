import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/core/format_money.dart';
import 'package:qirsh/domain/money.dart';

void main() {
  final cases = <(Money, String, String)>[
    (Money(39470, 'EGP'), '394', '.70'),
    (Money(5, 'EGP'), '0', '.05'),
    (Money(150000000, 'VND'), '150,000,000', ''),
    (Money(1234, 'KWD'), '1', '.234'),
    // Past 2^53 a double would round the last digits.
    (Money(9007199254740993, 'USD'), '90,071,992,547,409', '.93'),
  ];
  for (final (money, whole, fraction) in cases) {
    test('$money splits into $whole and "$fraction"', () {
      final p = moneyParts(money, 'en');
      expect((p.whole, p.fraction), (whole, fraction));
    });
  }

  test('a negative amount is its size plus a flag, never a minus', () {
    final p = moneyParts(Money(-1250, 'EGP'), 'en');
    expect((p.whole, p.fraction), ('12', '.50'));
    expect(p.sign, isNotEmpty);
  });
}
