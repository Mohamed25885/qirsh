import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/rate.dart';

Rate r(String s) => Rate.tryParse(s)!;

void main() {
  group('parsing', () {
    test('keeps a decimal exactly and writes it back without padding', () {
      expect(r('30.93').toString(), '30.93');
      expect(r('30.9300').toString(), '30.93');
      expect(r('0.0000395').toString(), '0.0000395');
      expect(r('5').toString(), '5');
    });

    test('reads the exponent form an API number may use', () {
      expect(r('3.95e-5').toString(), '0.0000395');
      expect(r('1.5E3').toString(), '1500');
    });

    test('reads Arabic-Indic digits and the Arabic decimal mark', () {
      expect(r('٣٠٫٩٣').toString(), '30.93');
    });

    test('refuses zero, negatives, junk and absurd sizes', () {
      for (final s in ['0', '0.0', '-1', 'abc', '', '1,5', '1e400', '1.']) {
        expect(Rate.tryParse(s), isNull, reason: s);
      }
    });
  });

  group('convert rounds once, half away from zero, to the target minor unit', () {
    test('2-decimal to 2-decimal', () {
      // 10.00 USD at 30.93 EGP = 309.30 EGP
      expect(
        r('30.93').convert(Money(1000, 'USD'), 'EGP'),
        Money(30930, 'EGP'),
      );
      // 0.01 USD at 30.935 = 0.30935 -> 0.31
      expect(r('30.935').convert(Money(1, 'USD'), 'EGP'), Money(31, 'EGP'));
      // 0.01 USD at 30.934 = 0.30934 -> 0.31; at 30.5 = 0.305 -> 0.31 (half up)
      expect(r('30.5').convert(Money(1, 'USD'), 'EGP'), Money(31, 'EGP'));
      expect(r('30.4').convert(Money(1, 'USD'), 'EGP'), Money(30, 'EGP'));
    });

    test('into a 0-decimal currency (VND)', () {
      // 10.00 USD at 25,000.5 VND = 250,005 VND
      expect(
        r('25000.5').convert(Money(1000, 'USD'), 'VND'),
        Money(250005, 'VND'),
      );
      // 0.01 USD at 25,000.5 = 250.005 -> 250
      expect(r('25000.5').convert(Money(1, 'USD'), 'VND'), Money(250, 'VND'));
      // 0.01 USD at 25,050 = 250.5 -> 251
      expect(r('25050').convert(Money(1, 'USD'), 'VND'), Money(251, 'VND'));
    });

    test('from a 0-decimal currency (VND) into EGP', () {
      // 150,000 VND at 0.00195 = 292.50 EGP
      expect(
        r('0.00195').convert(Money(150000, 'VND'), 'EGP'),
        Money(29250, 'EGP'),
      );
      // 1 VND at 0.00195 = 0.00195 -> 0.00
      expect(r('0.00195').convert(Money(1, 'VND'), 'EGP'), Money(0, 'EGP'));
    });

    test('into and from a 3-decimal currency (KWD)', () {
      // 1.000 KWD at 158.4 EGP = 158.40 EGP
      expect(
        r('158.4').convert(Money(1000, 'KWD'), 'EGP'),
        Money(15840, 'EGP'),
      );
      // 100.00 EGP at 0.00631 KWD = 0.631 KWD
      expect(
        r('0.00631').convert(Money(10000, 'EGP'), 'KWD'),
        Money(631, 'KWD'),
      );
      // 0.01 EGP at 0.0063 = 0.000063 -> 0.000 KWD
      expect(r('0.0063').convert(Money(1, 'EGP'), 'KWD'), Money(0, 'KWD'));
    });

    test('a negative amount rounds half away from zero too', () {
      expect(r('30.5').convert(Money(-1, 'USD'), 'EGP'), Money(-31, 'EGP'));
    });

    test('big amounts stay exact', () {
      expect(
        r('0.123456789').convert(Money(900000000000, 'VND'), 'USD'),
        Money(11111111010000, 'USD'),
      );
    });
  });

  group('implied rate of an Exchange', () {
    test('is received over sent, in major units', () {
      expect(
        Rate.implied(Money(10000, 'USD'), Money(309300, 'EGP')).toString(),
        '30.93',
      );
    });

    test('accounts for 0-decimal currencies', () {
      // 100.00 USD for 2,500,000 VND
      expect(
        Rate.implied(Money(10000, 'USD'), Money(2500000, 'VND')).toString(),
        '25000',
      );
      // 1,000,000 VND for 39.50 USD
      expect(
        Rate.implied(Money(1000000, 'VND'), Money(3950, 'USD')).toString(),
        '0.0000395',
      );
    });

    test('is rounded to 10 significant digits', () {
      expect(
        Rate.implied(Money(300, 'USD'), Money(1000, 'EGP')).toString(),
        '3.333333333',
      );
    });
  });
}
