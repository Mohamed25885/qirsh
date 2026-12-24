import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/domain/bill_split.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/money.dart';

const omar = SplitPerson('o', 'Omar');
const sara = SplitPerson('s', 'Sara');
const mona = SplitPerson('m', 'Mona');

SplitDish dish(
  String name,
  int minor,
  List<String> eaters, {
  int quantity = 1,
  Map<String, int>? percents,
}) => SplitDish(
  name: name,
  price: minor,
  quantity: quantity,
  eaters: eaters,
  percents: percents,
);

BillSplit bill({
  String currency = 'EGP',
  List<SplitDish> dishes = const [],
  List<SplitPerson> people = const [omar, sara, mona],
  bool includeMe = true,
}) => BillSplit.start(
  currency: currency,
  day: CalendarDay(2026, 12, 19),
).copyWith(people: people, includeMe: includeMe, dishes: dishes);

/// e7sebly's own example (#83).
final e7sebly = bill(
  dishes: [
    dish('Koshari', 9500, [splitMe]),
    dish('Mixed grill', 34000, [splitMe, 'o', 's']),
    dish('Tahini', 6000, [splitMe, 'o', 's', 'm']),
    dish('Mango', 12000, ['s', 'm'], quantity: 2),
  ],
);

int sum(Iterable<Money> all) => all.fold(0, (s, m) => s + m.minorUnits);

void main() {
  test('the known bill: 12% service, then 14% tax on it too', () {
    final shares = e7sebly.shares;
    expect(shares.dishes, Money(61500, 'EGP'));
    expect(shares.service, Money(7380, 'EGP'));
    expect(shares.tax, Money(9643, 'EGP'));
    expect(shares.total, Money(78523, 'EGP'));
    expect(shares.of.keys, [splitMe, 'o', 's', 'm']);
    expect(sum(shares.of.values), 78523);
  });

  test('a huge bill still adds up, and a free one shares its tip', () {
    final huge = bill(
      currency: 'IRR',
      dishes: [
        dish('Feast', 900000000000, [splitMe]),
        dish('Tea', 900000000001, ['o', 's']),
      ],
    ).copyWith(taxBp: 1000).shares;
    expect(sum(huge.of.values), huge.total.minorUnits);
    expect(huge.of.values.every((m) => m.minorUnits >= 0), isTrue);
    final free = bill(
      dishes: [
        dish('Water', 0, [splitMe]),
      ],
    ).copyWith(tip: 1001).shares;
    expect(free.of['o'], Money(250, 'EGP'));
    expect(sum(free.of.values), 1001);
  });

  test('tax can leave the service alone', () {
    final shares = e7sebly.copyWith(taxOnService: false).shares;
    expect(shares.tax, Money(8610, 'EGP'));
    expect(sum(shares.of.values), shares.total.minorUnits);
  });

  test('an equal dish gives its remainder to the first people', () {
    final shares = bill(
      currency: 'USD',
      dishes: [
        dish('Tea', 1000, ['o', 's', 'm']),
      ],
    ).shares;
    // USD starts with no tax and no service.
    expect(shares.total, Money(1000, 'USD'));
    expect(
      [
        for (final id in [splitMe, 'o', 's', 'm']) shares.of[id]!.minorUnits,
      ],
      [0, 334, 333, 333],
    );
  });

  test('a Partial Split goes by its percentages', () {
    final shares = bill(
      currency: 'USD',
      dishes: [
        dish('Rice pudding', 13500, ['s', 'm'], percents: {'s': 60, 'm': 40}),
      ],
    ).shares;
    expect(shares.of['s'], Money(8100, 'USD'));
    expect(shares.of['m'], Money(5400, 'USD'));
  });

  test(
    'delivery is equal among the people picked, discount and tip are not',
    () {
      final base = bill(
        currency: 'USD',
        dishes: [
          dish('A', 3000, ['o']),
          dish('B', 1000, ['s']),
        ],
      );
      expect(
        base.copyWith(delivery: 900).shares.of.values.map((m) => m.minorUnits),
        // Everyone, until someone is picked.
        [225, 3225, 1225, 225],
      );
      expect(
        base
            .copyWith(delivery: 900, deliveredTo: () => {'s', 'm'})
            .shares
            .of
            .values
            .map((m) => m.minorUnits),
        [0, 3000, 1450, 450],
      );
      final both = base.copyWith(discount: 400, tip: 200).shares;
      expect(both.total, Money(3800, 'USD'));
      expect(both.of['o'], Money(2850, 'USD'));
      expect(both.of['s'], Money(950, 'USD'));
    },
  );

  test('a deposit is credited to who paid it, not taken off the bill', () {
    final split = e7sebly.copyWith(deposit: 20000, depositBy: () => 'o');
    final before = e7sebly.shares, after = split.shares;
    expect(after.total, before.total);
    expect(after.of, before.of);
    expect(after.left, Money(58523, 'EGP'));
    expect(after.toPay('o'), Money(before.of['o']!.minorUnits - 20000, 'EGP'));
    expect(after.toPay('s'), before.of['s']);
    expect(
      sum([for (final id in split.everyone) after.toPay(id)]),
      after.left.minorUnits,
    );
  });

  test('shares add up to the total, whatever the bill', () {
    for (var seed = 1; seed < 400; seed++) {
      int n(int k, int max) => (seed * 7919 + k * 104729) % max;
      final split =
          bill(
            currency: seed.isEven ? 'EGP' : 'VND',
            includeMe: seed % 3 != 0,
            dishes: [
              for (var i = 0; i <= n(1, 5); i++)
                dish('d$i', 1 + n(i + 2, 9973), [
                  for (final (j, id) in ['o', 's', 'm'].indexed)
                    if (j == n(i, 3) || n(i + j, 2) == 0) id,
                ]),
            ],
          ).copyWith(
            taxBp: n(9, 2500),
            serviceBp: n(10, 1500),
            tip: n(11, 501),
            delivery: n(12, 301),
          );
      final off = split.copyWith(
        discount: n(13, split.shares.dishes.minorUnits + 1),
      );
      final shares = off.shares;
      expect(sum(shares.of.values), shares.total.minorUnits, reason: '$seed');
      expect(shares.of.values.every((m) => m.minorUnits >= 0), isTrue);
    }
  });

  test('a step is done only when what it needs is there', () {
    expect(bill(people: const []).isDone(SplitStep.people), isFalse);
    expect(bill(people: const [omar]).isDone(SplitStep.people), isTrue);
    expect(
      bill(people: const [omar], includeMe: false).isDone(SplitStep.people),
      isFalse,
    );
    expect(bill().isDone(SplitStep.dishes), isFalse);
    bool dishes(SplitDish d) => bill(dishes: [d]).isDone(SplitStep.dishes);
    expect(dishes(dish('Tea', 100, [])), isFalse);
    expect(dishes(dish('Tea', 100, ['o'])), isTrue);
    for (final (part, ok) in [(39, false), (40, true), (41, false)]) {
      expect(
        dishes(dish('Tea', 100, ['s', 'm'], percents: {'s': 60, 'm': part})),
        ok,
      );
    }
    expect(e7sebly.isDone(SplitStep.extras), isTrue);
    for (final wrong in [
      e7sebly.copyWith(discount: 61501),
      e7sebly.copyWith(deposit: 100),
      e7sebly.copyWith(deposit: 99999999, depositBy: () => 'o'),
      e7sebly.copyWith(delivery: 100, deliveredTo: () => {}),
    ]) {
      expect(wrong.isDone(SplitStep.extras), isFalse);
    }
  });

  test('someone who leaves the bill leaves every part of it', () {
    final split =
        bill(
              dishes: [
                dish(
                  'Rice',
                  9000,
                  ['o', 's', 'm'],
                  percents: {'o': 50, 's': 25, 'm': 25},
                ),
                dish('Tea', 1000, ['o']),
              ],
            )
            .copyWith(
              delivery: 300,
              deliveredTo: () => {'o', 's'},
              deposit: 500,
              depositBy: () => 'o',
            )
            .without('o');
    expect(split.people, [sara, mona]);
    // The parts no longer reach 100%, so the rest share it equally.
    expect(split.dishes[0].eaters, ['s', 'm']);
    expect(split.dishes[0].percents, isNull);
    expect(split.dishes[1].eaters, isEmpty);
    expect(split.deliveredTo, {'s'});
    expect(split.depositBy, isNull);
    final alone = bill(
      dishes: [
        dish('Tea', 1000, [splitMe, 'o']),
      ],
    ).without(splitMe);
    expect(alone.includeMe, isFalse);
    expect(alone.dishes.single.eaters, ['o']);
  });

  test('another currency keeps the numbers, and brings its own defaults', () {
    final usd = e7sebly.copyWith(tip: 550).inCurrency('USD');
    expect(usd.dishes.first.price, 9500);
    expect((usd.taxBp, usd.serviceBp), (0, 0));
    final vnd = e7sebly.copyWith(tip: 550).inCurrency('VND');
    expect((vnd.dishes.first.price, vnd.tip), (95, 6));
    expect(e7sebly.copyWith(rounding: -20).inCurrency('USD').rounding, -20);
    // Nor does a price that is all there was to pay get tax on top.
    final paid = BillSplit.start(
      currency: 'USD',
      day: CalendarDay(2026, 12, 19),
    ).copyWith(paidInFull: true).inCurrency('EGP');
    expect((paid.taxBp, paid.serviceBp), (0, 0));
    // What the user set stays.
    final own = e7sebly.copyWith(taxBp: 500).inCurrency('USD');
    expect((own.taxBp, own.serviceBp), (500, 0));
  });

  test('a receipt that is a little off is shared as the tax is', () {
    for (final gap in [20, -20]) {
      final shares = e7sebly.copyWith(rounding: gap).shares;
      expect(
        shares.total.minorUnits,
        e7sebly.shares.total.minorUnits + gap,
      );
      expect(
        shares.of.values.fold<int>(0, (s, m) => s + m.minorUnits),
        shares.total.minorUnits,
      );
    }
    // A draft from before it.
    final old = (jsonDecode(e7sebly.toJson()) as Map)..remove('rounding');
    expect(BillSplit.fromJson(jsonEncode(old)).rounding, 0);
  });

  test('a draft survives being written down', () {
    final split = e7sebly.copyWith(
      title: 'Abou Tarek',
      paidInFull: true,
      category: 'c',
      description: 'With the team',
      tags: {'t'},
      trip: '',
      step: SplitStep.extras,
      delivery: 3000,
      rounding: -20,
      deliveredTo: () => {'o'},
      deposit: 100,
      depositBy: () => 'm',
      taxOnService: false,
      dishes: [
        ...e7sebly.dishes,
        dish('Rice', 100, ['s', 'm'], percents: {'s': 60, 'm': 40}),
      ],
    );
    final back = BillSplit.fromJson(split.toJson());
    expect(back.toJson(), split.toJson());
    expect(back.shares.of, split.shares.of);
    expect((back.title, back.step), ('Abou Tarek', SplitStep.extras));
  });
}
