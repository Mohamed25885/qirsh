import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/domain/bill_split.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/receipt_rules.dart';

/// Every receipt here is invented.
void main() {
  BillSplit split(String items, [int paid = 0]) => formSplit(
    BillSplit.start(
      currency: 'EGP',
      day: CalendarDay(2026, 12, 28),
    ).copyWith(description: items),
    paid,
    name: 'Bill',
    rest: 'Rest',
  );
  List<(String, int, int)> dishes(BillSplit b) => [
    for (final d in b.dishes) (d.name, d.quantity, d.price),
  ];

  group('a line is', () {
    for (final (line, numbers, shape) in [
      // Settled: the maths, or one plain price.
      ('24 كفتة 12 2', null, null),
      ('٢٤ كفتة ١٢ ٢', null, null),
      ('24.32 مياه 12.1 2.00', null, null),
      ('Bread 5 1.00 5.00', null, null),
      ('Latte 70.00', null, null),
      ('2 Mango juice 120.00', null, null),
      ('Cake 2 x 45.00 90.00', null, null),
      ('Coke 330 ml 20.00', null, null),
      ('Lunch with friends', null, null),
      ('1001 Juice 3 12.1 36.48', null, null),
      ('100234 Milk 2 30.00', null, null),
      ('123456 40.00 Kofta', null, null),
      ('2 70.00 كفتة', null, null),
      // Unclear: nothing fits, or the last number can't be the price.
      ('40 كفتة 12 2', ['40', '12', '2'], '<>>'),
      ('٤٠ كفتة ١٢ ٢', ['40', '12', '2'], '<>>'),
      ('Combo 3 20.00 95.00', ['3', '20.00', '95.00'], '>>>'),
      ('40.50 12.10 Kofta 2.00', ['40.50', '12.10', '2.00'], '<<>'),
      ('70.00 كفتة 2', ['70.00', '2'], '<>'),
      ('1001 Rice 15 3 40', ['1001', '15', '3', '40'], '<>>>'),
      ('70.00 2 كفتة', ['70.00', '2'], '<<'),
      ('Latte 1,250.50 2', ['1,250.50', '2'], '>>'),
    ]) {
      test(line, () {
        final unclear = split(line).unclear;
        if (numbers == null) return expect(unclear, isEmpty);
        final read = ReceiptLine.of(unclear.single.line!, 2);
        expect(read.numbers, numbers);
        expect(read.shape, shape);
      });
    }

    test('not asked about when the whole receipt adds up to its total', () {
      const items = 'Combo 3 20.00 95.00\nTea 5.00';
      expect(split(items, 10000).unclear, isEmpty);
      expect(split(items, 12768).unclear, isEmpty, reason: 'tax and service');
      expect(split(items, 12800).unclear, hasLength(1), reason: 'rounding');
      expect(split(items, 20000).unclear, hasLength(1));
    });

    test('never asked about on a form that is no receipt', () {
      final b = formSplit(
        BillSplit.start(
          currency: 'EGP',
          day: CalendarDay(2026, 12, 28),
        ).copyWith(description: '40 Kofta 12 2'),
        5000,
        name: 'Bill',
      );
      expect(b.unclear, isEmpty);
    });
  });

  group('one answer', () {
    const items =
        '40 كفتة 12 2\n24 أرز 12 2\n45 بطاطس 14 3\n9 سلطة 8 1.5\nTea 5.00';
    const answer = LineAnswer(shape: '<>>', total: 0, quantity: 2);

    test('settles every unclear line of its layout, and no other', () {
      final before = split(items);
      expect(before.unclear, hasLength(3));
      final b = withAnswer(before, answer);
      expect(dishes(b).take(3), [
        ('كفتة', 2, 4000),
        ('أرز', 2, 2400),
        ('بطاطس', 3, 4500),
      ]);
      expect(dishes(b).last, ('Tea', 1, 500));
      expect(b.unclear, isEmpty);
      // 1.5 is no quantity: left as it was, and marked.
      expect(
        [for (final d in b.dishes) d.check],
        [
          false, false, false, true, false, //
        ],
      );
      expect(dishes(b)[3], dishes(before)[3]);
    });

    test('leaves a line of another layout unclear', () {
      final b = withAnswer(split('$items\nCombo 3 20.00 95.00'), answer);
      expect(b.unclear.single.name, 'Combo');
    });

    test('must fit: a total under the price of one, or over the bill', () {
      BillSplit read(int paid) =>
          withAnswer(split('40 Kofta 12 2', paid), answer);
      expect(read(0).dishes.single.check, isFalse);
      expect(read(3000).dishes.first.check, isTrue);
      const wrong = LineAnswer(shape: '<>>', total: 2, quantity: 1);
      expect(
        withAnswer(split('40 Kofta 12 2'), wrong).dishes.single.check,
        isTrue,
      );
    });

    test('of two numbers says the total, and what the other is', () {
      final b = split('70.00 كفتة 2\n35.00 شاي 1');
      expect(
        dishes(
          withAnswer(b, const LineAnswer(shape: '<>', total: 0, quantity: 1)),
        ),
        [('كفتة', 2, 7000), ('شاي', 1, 3500)],
      );
      final each = withAnswer(b, const LineAnswer(shape: '<>', total: 0));
      expect(dishes(each), [('كفتة', 1, 7000), ('شاي', 1, 3500)]);
    });

    test('still comes to the printed total', () {
      for (final (paid, names, tax) in [
        (9000, ['Kofta', 'Rice'], 0),
        (11491, ['Kofta', 'Rice'], 1400),
        (10000, ['Kofta', 'Rice', 'Rest'], 0),
      ]) {
        final before = split('50 Kofta 12 2\n40 Rice 15 3', paid);
        final b = withAnswer(before, answer, rest: 'Rest');
        expect(b.shares.total.minorUnits, paid);
        expect([for (final d in b.dishes) d.name], names);
        expect(b.taxBp, tax);
      }
    });

    test('works around the code a shop prints', () {
      final b = withAnswer(
        split('1001 Rice 15 3 40'),
        const LineAnswer(shape: '<>>>', total: 3, quantity: 2),
      );
      expect(dishes(b), [('Rice', 3, 4000)]);
      // One of the others must still be a price of one.
      final wrong = withAnswer(
        split('1001 Rice 50 3 40'),
        const LineAnswer(shape: '<>>>', total: 3, quantity: 2),
      );
      expect(wrong.dishes.single.check, isTrue);
      expect(b.unclear, isEmpty);
    });

    test('changes no dish of the user, whatever its name', () {
      var b = split('40 Kofta 12 2', 10000);
      final rest = b.dishes.last;
      expect((rest.name, rest.isRest), ('Rest', true));
      // One typed with that name, and a copy of the real one.
      b = b.copyWith(
        dishes: [
          const SplitDish(name: 'Rest', price: 1000),
          b.dishes.first,
          rest.copyWith(price: 500),
          rest.copyWith(price: 500),
        ],
      );
      final after = withAnswer(b, answer, rest: 'Rest');
      expect(dishes(after).first, ('Rest', 1, 1000));
      expect(after.shares.total.minorUnits, 10000);
      expect(after.dishes.where((d) => d.isRest), hasLength(2));
    });

    test('keeps who ate what, and dishes the user changed', () {
      var b = split('40 Kofta 12 2\n30 Rice 9 2', 7000);
      b = b.copyWith(
        dishes: [
          b.dishes[0].copyWith(eaters: ['p']),
          b.dishes[1].settledAs(name: 'Rice', price: 1000, quantity: 1),
          ...b.dishes.skip(2),
        ],
      );
      final after = withAnswer(b, answer, rest: 'Rest');
      expect(after.dishes.first.eaters, ['p']);
      expect(dishes(after)[1], ('Rice', 1, 1000));
    });
  });

  test('a number before a name reads as a price only if it can be one', () {
    expect(dishes(split('2 70.00 كفتة')), [('كفتة', 2, 7000)]);
    // Not the shop's own code, and a free line is no dish.
    expect(dishes(split('1001 70.00 2 كفتة', 150000)).first, (
      'كفتة',
      1,
      7000,
    ));
    expect(dishes(split('Bread 2 0.00')), isEmpty);
  });

  test('skipping marks the lines, and a dish the user changes is clear', () {
    final b = split('40 Kofta 12 2\nTea 5.00').skipUnclear();
    expect(b.unclear, isEmpty);
    expect([for (final d in b.dishes) d.check], [true, false]);
    final fixed = b.dishes.first.settledAs(name: 'Kofta', price: 1, quantity: 1);
    expect((fixed.check, fixed.line), (false, null));
  });

  test('an unfinished split keeps what is unclear', () {
    final b = split('40 Kofta 12 2\nTea 5.00', 9000);
    final back = BillSplit.fromJson(b.toJson());
    expect(back.unclear.single.line, b.unclear.single.line);
    expect(back.toJson(), b.toJson());
    expect(BillSplit.fromJson(b.skipUnclear().toJson()).unclear, isEmpty);
  });
}
