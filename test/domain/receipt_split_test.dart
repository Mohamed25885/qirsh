import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/domain/bill_split.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/receipt_rules.dart';

/// Every receipt here is invented.
void main() {
  BillSplit? split(String items, int? paid, {String currency = 'EGP'}) =>
      splitReceipt(
        BillSplit.start(
          currency: currency,
          day: CalendarDay(2026, 12, 23),
        ).copyWith(description: items),
        paid,
        rest: 'Rest',
      );
  List<(String, int, int)> dishes(BillSplit? b) => [
    for (final d in b!.dishes) (d.name, d.quantity, d.price),
  ];

  test('each item is a dish', () {
    expect(
      dishes(
        split(
          'Latte 70.00\n'
          '2 Mango juice 120.00\n'
          'Tea x4 60.00\n'
          'Cake 2 x 45.00 90.00\n'
          'شاي 2 30.00\n'
          'Soup ..... EGP 1,250.50',
          null,
        ),
      ),
      [
        ('Latte', 1, 7000),
        ('Mango juice', 2, 12000),
        ('Tea', 4, 6000),
        ('Cake', 2, 9000),
        ('شاي', 2, 3000),
        ('Soup', 1, 125050),
      ],
    );
  });

  test('Arabic digits, and a currency without cents', () {
    expect(dishes(split('شاي ٣٠٫٥٠', null)), [('شاي', 1, 3050)]);
    expect(dishes(split('Pho 65000', null, currency: 'VND')), [
      ('Pho', 1, 65000),
    ]);
  });

  test('lines that are no item are left out', () {
    expect(split('', 7000), isNull);
    expect(split('Lunch with friends\n12.50', 7000), isNull);
    expect(dishes(split('With friends\nTea 10.00', 1000)), [('Tea', 1, 1000)]);
  });

  group('it comes to what was paid', () {
    for (final (why, paid, names, tax, discount) in [
      ('the items alone', 10000, ['Tea', 'Cake'], 0, 0),
      ('the usual tax and service', 12768, ['Tea', 'Cake'], 1400, 0),
      ('more', 11000, ['Tea', 'Cake', 'Rest'], 0, 0),
      ('less', 9000, ['Tea', 'Cake'], 0, 1000),
    ]) {
      test(why, () {
        final b = split(
          'Tea 40.00\nCake 60.00',
          paid,
        )!.copyWith(people: const [SplitPerson('p', 'Omar')]);
        expect(b.shares.total.minorUnits, paid);
        expect([for (final d in b.dishes) d.name], names);
        expect((b.taxBp, b.discount), (tax, discount));
      });
    }
  });
}
