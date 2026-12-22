import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/core/digits.dart';
import 'package:qirsh/core/format_money.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/number_marks.dart';
import 'package:qirsh/domain/rate.dart';

void main() {
  rateMoneyLineTests();
  test('a calendar cell shows an amount in short', () {
    String egp(int minor) => moneyCompact(Money(minor, 'EGP'));
    expect(egp(33500), '335');
    expect(egp(8550), '86');
    expect(egp(20), '<1');
    expect(egp(99960), '1k');
    expect(egp(125000), '1.3k');
    expect(egp(-125000), '1.3k');
    expect(egp(3600000), '36k');
    expect(egp(99999900), '1m');
    expect(egp(250000000), '2.5m');
    expect(moneyCompact(Money(50500, 'VND')), '50,5k');
    expect(moneyCompact(Money(125000, 'EGP'), arabicIndic: true), '١٫٣k');
  });
  final cases = <(Money, String, String)>[
    (Money(39470, 'EGP'), '394', '.70'),
    (Money(5, 'EGP'), '0', '.05'),
    (Money(150000000, 'VND'), '150.000.000', ''),
    (Money(1234, 'KWD'), '1', '.234'),
    // Past 2^53 a double would round the last digits.
    (Money(9007199254740993, 'USD'), '90,071,992,547,409', '.93'),
  ];
  for (final (money, whole, fraction) in cases) {
    test('$money splits into $whole and "$fraction"', () {
      final p = moneyParts(money);
      expect((p.whole, p.fraction), (whole, fraction));
    });
  }

  test('a negative amount is its size plus a flag, never a minus', () {
    final p = moneyParts(Money(-1250, 'EGP'));
    expect((p.whole, p.fraction), ('12', '.50'));
    expect(p.sign, isNotEmpty);
  });

  test('plainAmount writes what an amount field takes back', () {
    for (final money in [
      Money(39470, 'EGP'),
      Money(5, 'EGP'),
      Money(150000000, 'VND'),
      Money(1234, 'KWD'),
      Money(120000, 'USD'),
    ]) {
      expect(Money.tryParse(plainAmount(money), money.currency), money);
    }
    expect(plainAmount(Money(120000, 'USD')), '1200.00');
    expect(plainAmount(Money(150000000, 'VND')), '150000000');
  });

  test('a rate line reads 1 X = rate Y, as one left-to-right run', () {
    final rate = Rate.tryParse('54.2')!;
    expect(
      rateLine('USD', rate, 'EGP'),
      '$ltrIsolateStart'
      '1 USD = 54.2 EGP$ltrIsolateEnd',
    );
    expect(
      rateLine('USD', rate, 'EGP', digits: toArabicIndic),
      '$ltrIsolateStart'
      '\u0661 USD = \u0665\u0664\u066B\u0662 EGP$ltrIsolateEnd',
    );
  });

  test('an amount to edit can be grouped, and still parses', () {
    expect(groupedAmount('50000.00'), '50,000.00');
    expect(groupedAmount('1234567'), '1,234,567');
    expect(groupedAmount('950.5'), '950.5');
    expect(groupedAmount('abc'), 'abc');
    expect(
      Money.tryParse(groupedAmount('50000.00'), 'EGP'),
      Money(5000000, 'EGP'),
    );
  });

  test(
    'moneyLine is "EGP 38,900.00" as one left-to-right run, with no sign',
    () {
      expect(
        moneyLine(Money(3890000, 'EGP'), 'en'),
        '$ltrIsolateStart'
        'EGP 38,900.00$ltrIsolateEnd',
      );
      expect(
        moneyLine(Money(-5000, 'EGP'), 'en', arabicIndic: true),
        '$ltrIsolateStart'
        'EGP \u0665\u0660\u066B\u0660\u0660$ltrIsolateEnd',
      );
    },
  );

  test('the Number format writes the marks, and plainAmount reads back', () {
    final money = Money(123456789, 'EGP');
    final dot = moneyParts(money, marks: NumberMarks.dot);
    expect((dot.whole, dot.fraction), ('1.234.567', ',89'));
    final comma = moneyParts(money, marks: NumberMarks.comma);
    expect((comma.whole, comma.fraction), ('1,234,567', '.89'));
    expect(
      moneyLine(money, 'en', marks: NumberMarks.dot),
      '$ltrIsolateStart'
      'EGP 1.234.567,89$ltrIsolateEnd',
    );
    expect(plainAmount(money, marks: NumberMarks.dot), '1234567,89');
    expect(groupedAmount('1234567,89', marks: NumberMarks.dot), '1.234.567,89');
    for (final marks in NumberMarks.values) {
      final text = groupedAmount(
        plainAmount(money, marks: marks),
        marks: marks,
      );
      expect(Money.tryParse(text, 'EGP', marks: marks), money);
    }
  });

  test('Default writes each currency its own way, "," and "." force one', () {
    final egp = Money(123456789, 'EGP'), eur = Money(123456789, 'EUR');
    String line(Money m, NumberMarks marks) {
      final p = moneyParts(m, marks: marks);
      return '${p.whole}${p.fraction}';
    }

    expect(line(egp, NumberMarks.standard), '1,234,567.89');
    expect(line(eur, NumberMarks.standard), '1.234.567,89');
    expect(line(eur, NumberMarks.comma), '1,234,567.89');
    expect(line(egp, NumberMarks.dot), '1.234.567,89');
    expect(plainAmount(eur), '1234567,89');
    expect(plainAmount(egp), '1234567.89');
    expect(plainAmount(egp, marks: NumberMarks.dot), '1234567,89');
    expect(
      moneyLine(eur, 'en', marks: NumberMarks.standard),
      '$ltrIsolateStart'
      'EUR 1.234.567,89$ltrIsolateEnd',
    );
  });

  test('with Arabic-Indic digits the marks are always ٬ and ٫', () {
    String shown(Money m, NumberMarks marks) {
      final p = moneyParts(m, marks: marks, arabicIndic: true);
      return '${p.whole}${p.fraction}';
    }

    // EUR under Default is dot style, EGP under "." is too: same reading.
    expect(shown(Money(100050, 'EUR'), NumberMarks.standard), '١٬٠٠٠٫٥٠');
    expect(shown(Money(100050, 'EGP'), NumberMarks.dot), '١٬٠٠٠٫٥٠');
    expect(shown(Money(100050, 'EGP'), NumberMarks.standard), '١٬٠٠٠٫٥٠');
    expect(shown(Money(100050, 'EUR'), NumberMarks.comma), '١٬٠٠٠٫٥٠');
    expect(
      moneyLine(Money(100050, 'EUR'), 'ar', arabicIndic: true),
      '$ltrIsolateStart'
      'EUR ١٬٠٠٠٫٥٠$ltrIsolateEnd',
    );
    // Western digits keep the style's own marks.
    expect(moneyParts(Money(100050, 'EUR')).whole, '1.000');
  });

  test('a rate never carries a comma, so its digits need no style', () {
    expect(Rate.tryParse('54.2')!.toString(), '54.2');
    expect(Rate.tryParse('54,2'), isNull);
  });
}

void rateMoneyLineTests() {
  group('rateMoneyLine', () {
    final r = Rate.tryParse('49.3')!;
    test('pads to two decimals and puts the quote code first', () {
      expect(rateMoneyLine('USD', r, 'EGP'), '\u20661 USD = EGP 49.30\u2069');
    });
    String line(
      String rate, {
      NumberMarks m = NumberMarks.standard,
      bool ai = false,
    }) => rateMoneyLine(
      'USD',
      Rate.tryParse(rate)!,
      'EGP',
      marks: m,
      arabicIndic: ai,
    );
    test('a rate from 1 up is rounded to 2 decimals', () {
      expect(line('49.3012345678'), '\u20661 USD = EGP 49.30\u2069');
      expect(line('49.3961'), '\u20661 USD = EGP 49.40\u2069');
      expect(line('1000'), '\u20661 USD = EGP 1,000.00\u2069');
      expect(line('1234.5'), '\u20661 USD = EGP 1,234.50\u2069');
      expect(
        line('1234.5', m: NumberMarks.dot),
        '\u20661 USD = EGP 1.234,50\u2069',
      );
      expect(line('1234.5678', ai: true), '\u2066١ USD = EGP ١٬٢٣٤٫٥٧\u2069');
    });
    test('a rate below 1 shows 4 significant digits', () {
      expect(line('0.0185312'), '\u20661 USD = EGP 0.01853\u2069');
      expect(line('0.0000412345'), '\u20661 USD = EGP 0.00004123\u2069');
      expect(line('0.0185'), '\u20661 USD = EGP 0.0185\u2069');
      expect(line('0.5'), '\u20661 USD = EGP 0.50\u2069');
      expect(line('0.99999'), '\u20661 USD = EGP 1.00\u2069');
      expect(
        line('0.0000412345', m: NumberMarks.dot),
        '\u20661 USD = EGP 0,00004123\u2069',
      );
      expect(line('0.0185312', ai: true), '\u2066١ USD = EGP ٠٫٠١٨٥٣\u2069');
    });
    test('follows the Number format and Arabic-Indic digits', () {
      expect(
        rateMoneyLine(
          'USD',
          Rate.tryParse('1234.5')!,
          'EGP',
          marks: NumberMarks.dot,
        ),
        '\u20661 USD = EGP 1.234,50\u2069',
      );
      expect(
        rateMoneyLine('USD', r, 'EGP', arabicIndic: true),
        '\u2066١ USD = EGP ٤٩٫٣٠\u2069',
      );
    });
  });
}
