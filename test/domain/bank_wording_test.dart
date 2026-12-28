import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/domain/bank_wording.dart';

/// Every message here is invented.
void main() {
  group('one wording, whatever its amount, card, day and names', () {
    for (final same in [
      [
        'A hold of EGP 120.00 on card 1111 is pending at Noon on 12/12/2026',
        'A hold of EGP 9,400.50 on card 2222 is pending at Blue Nile on 01/01/2027',
      ],
      [
        'EGP 300 commission on account 1234 for Omar Ali',
        'EGP 41.20 commission on account 7777 for Mona',
      ],
      [
        'تم قيد مبلغ ٣٠٠ جنيه على حسابك رقم ١٢٣٤',
        'تم قيد مبلغ 1,250.00 جنيه علي حسابك رقم 9876',
      ],
      ['رسوم خدمة 20 جنيه من بطاقتك 1111', 'رسوم خدمه ٤٥ جنيه من بطاقتك ٢٢٢٢'],
    ]) {
      test(same.first, () {
        final [a, b] = [for (final t in same) bankWording(t)];
        expect(a, isNotNull);
        expect(a, b);
      });
    }
  });

  test('another wording is another one', () {
    expect({
      for (final t in [
        'A hold of EGP 120 on card 1111 is pending',
        'Deposit of EGP 120 to your account 1111',
        'EGP 120 commission on account 1111',
        'Incoming transfer of EGP 120 to account 1111',
        'Outgoing transfer of EGP 120 to account 1111',
        'رسوم خدمة 20 جنيه من بطاقتك 1111',
        'ايداع نقدي بمبلغ 20 جنيه في حسابك 1111',
      ])
        bankWording(t),
    }, hasLength(7));
  });

  test('only words of its own list are in it', () {
    final said = bankWording(
      'Dear Omar Ali, ref 482913: a hold of EGP 95.50 on card 1111 at Nile '
      'Grill is pending',
    )!;
    for (final word in ['omar', 'ali', 'nile', 'grill']) {
      expect(said.split(' '), isNot(contains(word)));
    }
    expect(said, isNot(contains(RegExp(r'\d'))));
  });

  test('too few known words are no wording', () {
    expect(bankWording('Omar 500'), isNull);
    expect(bankWording('EGP 500 at Nile'), isNull);
  });
}
