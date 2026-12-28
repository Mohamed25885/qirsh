import 'dart:convert';

import 'calendar_day.dart';
import 'money.dart';

/// The id of the user in a Bill Split. Everyone else is a Person (ADR 0034).
const splitMe = 'me';

/// The steps of a Bill Split, in order.
enum SplitStep { people, dishes, extras, whoPaid, share }

/// A Person in a bill.
final class SplitPerson {
  const SplitPerson(this.id, this.name);

  final String id;
  final String name;

  @override
  bool operator ==(Object other) =>
      other is SplitPerson && other.id == id && other.name == name;

  @override
  int get hashCode => Object.hash(id, name);
}

/// 100 shared equally: 34, 33 and 33 for three.
Map<String, int> equalPercents(List<String> ids) => {
  for (final (i, id) in ids.indexed)
    id: 100 ~/ ids.length + (i < 100 % ids.length ? 1 : 0),
};

/// One line of the bill.
final class SplitDish {
  const SplitDish({
    required this.name,
    required this.price,
    this.quantity = 1,
    this.eaters = const [],
    this.percents,
    this.line,
    this.check = false,
    this.isRest = false,
    this.layout,
  });

  final String name;

  /// Of the whole line, in the bill's minor units: 120.00 for "Mango ×2".
  final int price;
  final int quantity;

  /// Who shared it.
  final List<String> eaters;

  /// A Partial Split: the whole percent of each of [eaters]. Null when they
  /// share it equally.
  final Map<String, int>? percents;

  /// The receipt's line it was read from, while its numbers can't be told
  /// apart (ADR 0065).
  final String? line;

  /// Its price is a guess the user should look at.
  final bool check;

  /// What the other dishes don't explain of the receipt's total.
  final bool isRest;

  /// The saved answer that filled it in without asking (ADR 0066), until the
  /// user edits it.
  final String? layout;

  /// How much of a Partial Split has someone; 100 when it is right.
  int get assigned => percents?.values.fold<int>(0, (s, p) => s + p) ?? 100;

  bool get isDone => eaters.isNotEmpty && assigned == 100;

  /// This with what it is known to be: nothing in it is a guess any more.
  SplitDish settledAs({
    required String name,
    required int price,
    required int quantity,
    String? layout,
  }) => SplitDish(
    name: name,
    price: price,
    quantity: quantity,
    eaters: eaters,
    percents: percents,
    layout: layout,
  );

  /// This, a guess for the user to look at.
  SplitDish toCheck() => SplitDish(
    name: name,
    price: price,
    quantity: quantity,
    eaters: eaters,
    percents: percents,
    check: true,
  );

  /// This, shared by those in [percents]: equally when their parts say so.
  SplitDish sharedBy(Map<String, int> percents) {
    final eaters = [...percents.keys];
    final equal = equalPercents(eaters);
    return copyWith(
      eaters: eaters,
      percents: () =>
          eaters.every((id) => equal[id] == percents[id]) ? null : percents,
    );
  }

  SplitDish copyWith({
    String? name,
    int? price,
    int? quantity,
    List<String>? eaters,
    Map<String, int>? Function()? percents,
  }) => SplitDish(
    name: name ?? this.name,
    price: price ?? this.price,
    quantity: quantity ?? this.quantity,
    eaters: eaters ?? this.eaters,
    percents: percents == null ? this.percents : percents(),
    line: line,
    check: check,
    isRest: isRest,
    layout: layout,
  );
}

/// What everyone's part of a bill comes to. Everything is in whole minor units
/// and adds up exactly.
final class SplitShares {
  const SplitShares._({
    required this.dishes,
    required this.service,
    required this.tax,
    required this.total,
    required this.of,
    required this.left,
    required this.depositBy,
  });

  final Money dishes;
  final Money service;
  final Money tax;
  final Money total;

  /// Each one's part of [total], in the order of the bill.
  final Map<String, Money> of;

  /// What is left to pay of [total] after the deposit.
  final Money left;
  final String? depositBy;

  /// What [id] still has to pay: their part, less the deposit they paid. Below
  /// zero when that was more.
  Money toPay(String id) => id == depositBy
      ? Money(
          of[id]!.minorUnits - total.minorUnits + left.minorUnits,
          total.currency,
        )
      : of[id]!;
}

/// A bill being split: its dishes, who shares them and what comes on top (ADR
/// 0034). It is a plain draft: the screens and the sums don't care whether it
/// was typed or read from a receipt. Amounts are minor units of [currency],
/// percentages of [taxBp] and [serviceBp] hundredths of one.
final class BillSplit {
  const BillSplit({
    required this.currency,
    required this.day,
    required this.taxBp,
    required this.serviceBp,
    this.title = '',
    this.step = SplitStep.people,
    this.includeMe = true,
    this.people = const [],
    this.dishes = const [],
    this.taxOnService = true,
    this.discount = 0,
    this.tip = 0,
    this.delivery = 0,
    this.rounding = 0,
    this.deliveredTo,
    this.deposit = 0,
    this.depositBy,
    this.payer = splitMe,
    this.account,
    this.into = const {},
    this.paidInFull = false,
    this.category,
    this.description = '',
    this.tags = const {},
    this.trip,
    this.source,
    this.printed = 0,
  });

  /// An empty bill, with the usual tax and service of [currency].
  factory BillSplit.start({
    required String currency,
    required CalendarDay day,
  }) => BillSplit(
    currency: currency,
    day: day,
    taxBp: defaultTaxBp(currency),
    serviceBp: defaultServiceBp(currency),
  );

  /// Egypt's VAT and usual service; elsewhere the user says.
  static int defaultTaxBp(String currency) => currency == 'EGP' ? 1400 : 0;
  static int defaultServiceBp(String currency) => currency == 'EGP' ? 1200 : 0;

  final String currency;
  final CalendarDay day;

  /// What it was read from, a Pending Entry, a Reading Job or a Review Item:
  /// saving the split settles that, or the bill would count twice.
  final String? source;

  /// The total of the receipt it was read from, 0 when there is none.
  final int printed;

  /// Where it was, such as "Abou Tarek"; empty when not said.
  final String title;
  final SplitStep step;
  final bool includeMe;

  /// The others.
  final List<SplitPerson> people;
  final List<SplitDish> dishes;
  final int taxBp;
  final int serviceBp;
  final bool taxOnService;
  final int discount;
  final int tip;
  final int delivery;

  /// What a scanned receipt's printed total is over its dishes, tax and
  /// service, or under them when negative: receipts round. Shared as tax is.
  final int rounding;

  /// Who shares [delivery]; null for everyone.
  final Set<String>? deliveredTo;
  final int deposit;
  final String? depositBy;

  /// Who paid the restaurant; the user, or a Person.
  final String payer;

  /// The Account the user paid with: the whole bill, or only their share when
  /// someone else paid.
  final String? account;

  /// The Account each other Person's Payback comes into, when the user paid.
  final Map<String, String> into;

  /// Its price is what was paid, tax and all (Add Expense): no currency brings
  /// its usual tax and service.
  final bool paidInFull;

  /// What the user picked on Add Expense for their share: its Category (null
  /// for Food), Description, Tags, and the Trip the bill is on (empty for none,
  /// null for the one of its day).
  final String? category;
  final String description;
  final Set<String> tags;
  final String? trip;

  bool get iPaid => payer == splitMe;

  /// Whether finishing it saves anything (ADR 0034).
  bool get saves => includeMe;

  /// Who has to pay the user back.
  List<String> get owing => [
    if (includeMe && iPaid)
      for (final p in people)
        if (shares.toPay(p.id).minorUnits > 0) p.id,
  ];

  /// Whether there is nothing in it worth keeping.
  bool get isEmpty => people.isEmpty && dishes.isEmpty && title.isEmpty;

  /// The ids of all in it, the user first.
  List<String> get everyone => [
    if (includeMe) splitMe,
    for (final p in people) p.id,
  ];

  /// Whether [step] has all it needs.
  bool isDone(SplitStep step) => switch (step) {
    SplitStep.people => everyone.length > 1,
    SplitStep.dishes => dishes.isNotEmpty && dishes.every((d) => d.isDone),
    SplitStep.extras =>
      discount <= _dishes &&
          (delivery == 0 || _delivered.isNotEmpty) &&
          (deposit == 0 ||
              depositBy != null && deposit <= shares.total.minorUnits),
    SplitStep.whoPaid =>
      !saves || account != null && owing.every(into.containsKey),
    SplitStep.share => true,
  };

  /// The dishes whose numbers on the receipt can't be told apart.
  List<SplitDish> get unclear => [
    for (final d in dishes)
      if (d.line != null) d,
  ];

  /// This without the question about them: they are only marked.
  BillSplit skipUnclear() => copyWith(
    dishes: [for (final d in dishes) d.line == null ? d : d.toCheck()],
  );

  int get _dishes => dishes.fold(0, (sum, d) => sum + d.price);

  List<String> get _delivered => [
    for (final id in everyone)
      if (deliveredTo?.contains(id) ?? true) id,
  ];

  SplitShares get shares {
    final ids = everyone;
    final ordered = {for (final id in ids) id: 0};
    for (final d in dishes) {
      _deal(d.price, {
        for (final id in ids)
          if (d.eaters.contains(id)) id: d.percents?[id] ?? 1,
      }, ordered);
    }
    final inDishes = _dishes;
    final service = _part(inDishes, serviceBp);
    final tax = _part(inDishes + (taxOnService ? service : 0), taxBp);
    final sums = {...ordered};
    // Everything was free: what comes on top is shared equally.
    final weights = inDishes == 0 ? {for (final id in ids) id: 1} : ordered;
    for (final extra in [service, tax, tip]) {
      _deal(extra, weights, sums);
    }
    _deal(rounding.abs(), weights, sums, sign: rounding.sign);
    _deal(discount, ordered, sums, sign: -1);
    _deal(delivery, {for (final id in _delivered) id: 1}, sums);
    final total =
        inDishes + service + tax + tip + delivery + rounding - discount;
    Money money(int minor) => Money(minor, currency);
    return SplitShares._(
      dishes: money(inDishes),
      service: money(service),
      tax: money(tax),
      total: money(total),
      of: sums.map((id, minor) => MapEntry(id, money(minor))),
      left: money(depositBy == null ? total : total - deposit),
      depositBy: depositBy,
    );
  }

  /// [bp] hundredths of a percent of [amount], rounded half up.
  static int _part(int amount, int bp) => (amount * bp + 5000) ~/ 10000;

  /// Adds [amount] to [sums] in proportion to [weights]. What doesn't divide
  /// goes one minor unit at a time to the first of them, as a Spread's does
  /// (ADR 0020).
  static void _deal(
    int amount,
    Map<String, int> weights,
    Map<String, int> sums, {
    int sign = 1,
  }) {
    final all = weights.values.fold(0, (s, w) => s + w);
    if (all == 0) return;
    // A big bill in a small currency times a big weight is over 64 bits.
    final whole = BigInt.from(amount), of = BigInt.from(all);
    final parts = weights.map(
      (id, w) => MapEntry(id, (whole * BigInt.from(w) ~/ of).toInt()),
    );
    var rest = amount - parts.values.fold(0, (s, p) => s + p);
    for (final MapEntry(key: id, value: part) in parts.entries) {
      final extra = rest > 0 && weights[id]! > 0 ? 1 : 0;
      rest -= extra;
      sums[id] = sums[id]! + sign * (part + extra);
    }
  }

  /// This without [id], who leaves every dish too. A Partial Split that loses
  /// someone is shared equally by the rest.
  BillSplit without(String id) => copyWith(
    includeMe: id == splitMe ? false : null,
    people: [
      for (final p in people)
        if (p.id != id) p,
    ],
    dishes: [
      for (final d in dishes)
        d.eaters.contains(id)
            ? d.copyWith(
                eaters: [
                  for (final e in d.eaters)
                    if (e != id) e,
                ],
                percents: () => null,
              )
            : d,
    ],
    deliveredTo: () => deliveredTo?.difference({id}),
    depositBy: () => depositBy == id ? null : depositBy,
    payer: payer == id ? splitMe : null,
    into: {...into}..remove(id),
  );

  /// The same numbers in [other]: 95.00 EGP becomes 95.00 USD. The usual tax
  /// and service change with it, unless the user set others.
  BillSplit inCurrency(String other) {
    final from = Money.unitOf(currency), to = Money.unitOf(other);
    int same(int minor) => (minor * to + from ~/ 2) ~/ from;
    return copyWith(
      currency: other,
      taxBp: !paidInFull && taxBp == defaultTaxBp(currency)
          ? defaultTaxBp(other)
          : null,
      serviceBp: !paidInFull && serviceBp == defaultServiceBp(currency)
          ? defaultServiceBp(other)
          : null,
      dishes: [for (final d in dishes) d.copyWith(price: same(d.price))],
      discount: same(discount),
      tip: same(tip),
      delivery: same(delivery),
      rounding: rounding.sign * same(rounding.abs()),
      deposit: same(deposit),
      printed: same(printed),
    );
  }

  BillSplit copyWith({
    String? currency,
    CalendarDay? day,
    String? title,
    SplitStep? step,
    bool? includeMe,
    List<SplitPerson>? people,
    List<SplitDish>? dishes,
    int? taxBp,
    int? serviceBp,
    bool? taxOnService,
    int? discount,
    int? tip,
    int? delivery,
    int? rounding,
    Set<String>? Function()? deliveredTo,
    int? deposit,
    String? Function()? depositBy,
    String? payer,
    String? Function()? account,
    Map<String, String>? into,
    bool? paidInFull,
    String? category,
    String? description,
    Set<String>? tags,
    String? trip,
    String? source,
    int? printed,
  }) => BillSplit(
    currency: currency ?? this.currency,
    day: day ?? this.day,
    title: title ?? this.title,
    step: step ?? this.step,
    includeMe: includeMe ?? this.includeMe,
    people: people ?? this.people,
    dishes: dishes ?? this.dishes,
    taxBp: taxBp ?? this.taxBp,
    serviceBp: serviceBp ?? this.serviceBp,
    taxOnService: taxOnService ?? this.taxOnService,
    discount: discount ?? this.discount,
    tip: tip ?? this.tip,
    delivery: delivery ?? this.delivery,
    rounding: rounding ?? this.rounding,
    deliveredTo: deliveredTo == null ? this.deliveredTo : deliveredTo(),
    deposit: deposit ?? this.deposit,
    depositBy: depositBy == null ? this.depositBy : depositBy(),
    payer: payer ?? this.payer,
    account: account == null ? this.account : account(),
    into: into ?? this.into,
    paidInFull: paidInFull ?? this.paidInFull,
    category: category ?? this.category,
    description: description ?? this.description,
    tags: tags ?? this.tags,
    trip: trip ?? this.trip,
    source: source ?? this.source,
    printed: printed ?? this.printed,
  );

  String toJson() => jsonEncode({
    'currency': currency,
    'day': '$day',
    'title': title,
    'step': step.name,
    'includeMe': includeMe,
    'people': [
      for (final p in people) {'id': p.id, 'name': p.name},
    ],
    'dishes': [
      for (final d in dishes)
        {
          'name': d.name,
          'price': d.price,
          'quantity': d.quantity,
          'eaters': d.eaters,
          'percents': d.percents,
          'line': d.line,
          'check': d.check,
          'isRest': d.isRest,
          'layout': d.layout,
        },
    ],
    'taxBp': taxBp,
    'serviceBp': serviceBp,
    'taxOnService': taxOnService,
    'discount': discount,
    'tip': tip,
    'delivery': delivery,
    'rounding': rounding,
    'deliveredTo': deliveredTo?.toList(),
    'deposit': deposit,
    'depositBy': depositBy,
    'payer': payer,
    'account': account,
    'into': into,
    'paidInFull': paidInFull,
    'category': category,
    'description': description,
    'tags': [...tags],
    'trip': trip,
    'source': source,
    'printed': printed,
  });

  factory BillSplit.fromJson(String text) {
    final j = jsonDecode(text) as Map<String, Object?>;
    List<Map<String, Object?>> rows(String key) =>
        (j[key]! as List).cast<Map<String, Object?>>();
    return BillSplit(
      currency: j['currency']! as String,
      day: CalendarDay.parse(j['day']! as String),
      title: j['title']! as String,
      step: SplitStep.values.byName(j['step']! as String),
      includeMe: j['includeMe']! as bool,
      people: [
        for (final p in rows('people'))
          SplitPerson(p['id']! as String, p['name']! as String),
      ],
      dishes: [
        for (final d in rows('dishes'))
          SplitDish(
            name: d['name']! as String,
            price: d['price']! as int,
            quantity: d['quantity']! as int,
            eaters: List.from(d['eaters']! as List),
            percents: switch (d['percents']) {
              final Map<String, Object?> parts => Map.from(parts),
              _ => null,
            },
            line: d['line'] as String?,
            check: d['check'] as bool? ?? false,
            isRest: d['isRest'] as bool? ?? false,
            layout: d['layout'] as String?,
          ),
      ],
      taxBp: j['taxBp']! as int,
      serviceBp: j['serviceBp']! as int,
      taxOnService: j['taxOnService']! as bool,
      discount: j['discount']! as int,
      tip: j['tip']! as int,
      delivery: j['delivery']! as int,
      rounding: j['rounding'] as int? ?? 0,
      deliveredTo: switch (j['deliveredTo']) {
        final List<Object?> ids => Set.from(ids),
        _ => null,
      },
      deposit: j['deposit']! as int,
      depositBy: j['depositBy'] as String?,
      payer: j['payer'] as String? ?? splitMe,
      account: j['account'] as String?,
      into: Map.from(j['into'] as Map? ?? const {}),
      paidInFull: j['paidInFull'] as bool? ?? false,
      category: j['category'] as String?,
      description: j['description'] as String? ?? '',
      tags: Set.from(j['tags'] as List? ?? const []),
      trip: j['trip'] as String?,
      source: j['source'] as String?,
      printed: j['printed'] as int? ?? 0,
    );
  }
}
