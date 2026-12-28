import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/domain/bill_split.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/receipt_rules.dart';

/// Every receipt here is invented.
void main() {
  BillSplit split(String items, int paid, {String currency = 'EGP'}) =>
      formSplit(
        BillSplit.start(
          currency: currency,
          day: CalendarDay(2026, 12, 23),
        ).copyWith(description: items),
        paid,
        name: 'Bill',
        rest: 'Rest',
      );
  List<(String, int, int)> dishes(BillSplit b) => [
    for (final d in b.dishes) (d.name, d.quantity, d.price),
  ];

  test('the total of a line is found wherever it stands', () {
    // A table of quantity, price of one, item and total, turned round by its
    // Arabic. The prices of one are cut, not rounded.
    expect(
      dishes(
        split(
          'Table 12 Persons # 3\n'
          'طاولة 12 أفراد 3\n'
          '24.32 مياه 12.1 2.00\n'
          '15.79 سلطة 15.7 1.00\n'
          '153.5 فراخ 153.5 1.00\n'
          '408.7 2.00 كفتة 204.3\n'
          'Bread 5 1.00 5.00\n'
          '2 35.00 Tea 70.00\n'
          'Table water 2 10.00 20.00',
          0,
        ),
      ),
      [
        ('مياه', 2, 2432),
        ('سلطة', 1, 1579),
        ('فراخ', 1, 15350),
        ('كفتة', 2, 40870),
        ('Bread', 5, 500),
        ('Tea', 2, 7000),
        ('Table water', 2, 2000),
      ],
    );
    // Words of a table's seats are also in dishes, and a currency is no name.
    expect(
      dishes(
        split(
          'بيتزا أفراد 120\n'
          'بيتزا أفراد 2 60 120\n'
          'طاولة مشويات 350\n'
          'Guest 2 menu 200\n'
          'Coffee 2 35.00 70.00 SAR',
          0,
        ),
      ),
      [
        ('بيتزا أفراد', 1, 12000),
        ('بيتزا أفراد', 2, 12000),
        ('طاولة مشويات', 1, 35000),
        ('Guest 2 menu', 1, 20000),
        ('Coffee', 2, 7000),
      ],
    );
    // Three decimals, and a price of one that was cut.
    expect(dishes(split('4.000 1.333 3 Coffee', 0, currency: 'KWD')), [
      ('Coffee', 3, 4000),
    ]);
    // Three numbers that don't fit: the last is the price until the user says.
    expect(dishes(split('Combo 3 20.00 95.00', 0)), [('Combo', 3, 9500)]);
  });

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
          0,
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

  test('a quantity is not thousands, nor the price of one', () {
    expect(dishes(split('Pizza 2 150.00\nLatte 2 35.00 70.00', 0)), [
      ('Pizza', 2, 15000),
      ('Latte', 2, 7000),
    ]);
  });

  test('a name keeps its spelling', () {
    expect(dishes(split('أرز مشوى ٢ ١٢٠٫٠٠ ج.م', 0)), [
      ('أرز مشوى', 2, 12000),
    ]);
  });

  test('what the dishes come to was paid in full, in any currency', () {
    final b = split('Tea 40.00\nCake 60.00', 10000, currency: 'USD');
    expect((b.paidInFull, b.shares.total.minorUnits), (true, 10000));
  });

  test('Arabic digits, and a currency without cents', () {
    expect(dishes(split('شاي ٣٠٫٥٠', 0)), [('شاي', 1, 3050)]);
    expect(dishes(split('Pho 65000', 0, currency: 'VND')), [
      ('Pho', 1, 65000),
    ]);
  });

  test('lines that are no item are left out', () {
    for (final text in [
      '',
      'Lunch with friends\n12.50',
      'Lunch with 4 friends',
      'Coke 330 ml',
    ]) {
      expect(dishes(split(text, 7000)), [('Bill', 1, 7000)], reason: text);
      expect(dishes(split(text, 0)), isEmpty, reason: text);
    }
    expect(dishes(split('With friends\nTea 10.00', 1000)), [('Tea', 1, 1000)]);
  });

  group('it comes to what was paid', () {
    for (final (why, paid, names, tax, discount) in [
      ('the items alone', 10000, ['Tea', 'Cake'], 0, 0),
      ('the usual tax and service', 12768, ['Tea', 'Cake'], 1400, 0),
      ('a little more than those', 12788, ['Tea', 'Cake'], 1400, 0),
      ('a little less than those', 12748, ['Tea', 'Cake'], 1400, 0),
      ('1% more than those', 12896, ['Tea', 'Cake'], 1400, 0),
      ('over 1% more', 12898, ['Tea', 'Cake', 'Rest'], 0, 0),
      ('more', 11000, ['Tea', 'Cake', 'Rest'], 0, 0),
      ('less', 9000, ['Tea', 'Cake'], 0, 1000),
    ]) {
      test(why, () {
        final b = split(
          'Tea 40.00\nCake 60.00',
          paid,
        ).copyWith(people: const [SplitPerson('p', 'Omar')]);
        expect(b.shares.total.minorUnits, paid);
        expect([for (final d in b.dishes) d.name], names);
        expect((b.taxBp, b.discount), (tax, discount));
        expect(b.rounding, tax == 0 ? 0 : paid - 12768);
      });
    }
  });
}
