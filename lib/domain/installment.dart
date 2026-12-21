import 'dart:math';

import 'calendar_day.dart';
import 'money.dart';

/// How an Installment Plan's quoted rate is charged (GLOSSARY). [flat] and
/// [reducing] keep the names the old `RateType` used, so a persisted plan
/// stays readable (ADR 0038).
enum FinancingMethod {
  /// Interest on the whole principal for the whole period.
  flat,

  /// Interest on what is still owed each month.
  reducing,

  /// A commission charged once and separately, on top of the principal
  /// installments; it is never spread across them.
  upfrontCommission,

  /// A commission added to the financed balance and distributed across the
  /// installments.
  financedCommission,
}

/// What a quoted rate is quoted against (GLOSSARY). A commission method's
/// rate is always a one-time fraction of the principal, whatever this says.
enum RateBasis {
  /// A yearly rate: 18% a year.
  annual,

  /// A monthly rate: 1.5% a month.
  monthly,

  /// A single charge, taken once.
  oneTime,
}

/// The most a quoted rate can be, in basis points (400%).
const maxRateBp = 40000;

/// The most Installments a plan may have.
const maxInstallmentMonths = 360;

/// The periods the plan form offers, in months (ADR 0038, #104). The domain
/// still accepts 1 to [maxInstallmentMonths]; this is only what the UI shows.
const installmentDurations = [3, 6, 9, 10, 12, 18, 24, 30, 36, 40, 48];

/// The rate bases a [method] allows (#110): an interest method is quoted a
/// year or a month at a time, a commission method is always a one-time
/// fraction of the principal. The form offers only these, so a contradictory
/// combination cannot be chosen.
List<RateBasis> rateBasesFor(FinancingMethod method) => switch (method) {
  FinancingMethod.flat || FinancingMethod.reducing => const [
    RateBasis.annual,
    RateBasis.monthly,
  ],
  FinancingMethod.upfrontCommission ||
  FinancingMethod.financedCommission => const [RateBasis.oneTime],
};

/// The rate basis a [method] starts on (the first of [rateBasesFor]).
RateBasis defaultBasisFor(FinancingMethod method) =>
    rateBasesFor(method).first;

/// The annual True Cost of a plan (ADR 0038), in percent: the [nominalPercent]
/// headline (twelve times the monthly rate) and the [effectivePercent]
/// ((1 + monthly rate)¹² − 1), shown alongside whenever the two differ.
final class TrueCost {
  const TrueCost({
    required this.nominalPercent,
    required this.effectivePercent,
  });

  /// Twelve times the monthly rate, in percent (31.7 for the 18% flat case).
  final double nominalPercent;

  /// The compounded annual rate, in percent (36.8 for the 18% flat case).
  final double effectivePercent;
}

/// One dated cash flow for the True-Cost solve (ADR 0038):
/// [monthsFromStart] months after the purchase, [minorUnits] positive for
/// money the customer pays back and negative for the purchase itself.
final class TrueCostFlow {
  const TrueCostFlow(this.monthsFromStart, this.minorUnits);

  final int monthsFromStart;
  final int minorUnits;
}

/// Solves the monthly rate that discounts [flows] to zero, then reports the
/// nominal and effective annual figures. Null when no rate solves it: the
/// repayments do not cover the purchase, or no bracket can be found.
///
/// The upper bound of the search is expanded until the value turns negative,
/// so a short plan with a big one-time charge (a monthly rate above 100%)
/// still solves. No annual figure is ever capped.
TrueCost? solveTrueCost(List<TrueCostFlow> flows) {
  double npv(double rate) {
    var sum = 0.0;
    for (final f in flows) {
      sum += f.minorUnits / pow(1 + rate, f.monthsFromStart);
    }
    return sum;
  }

  final atZero = npv(0);
  if (atZero == 0) {
    return const TrueCost(nominalPercent: 0, effectivePercent: 0);
  }
  if (atZero < 0) return null;
  var lo = 0.0;
  var hi = 1.0;
  var expansions = 0;
  while (npv(hi) > 0) {
    lo = hi;
    hi *= 2;
    if (++expansions > 64) return null;
  }
  for (var i = 0; i < 200; i++) {
    final mid = (lo + hi) / 2;
    if (npv(mid) > 0) {
      lo = mid;
    } else {
      hi = mid;
    }
  }
  final monthly = (lo + hi) / 2;
  return TrueCost(
    nominalPercent: _percent(monthly * 12),
    effectivePercent: _percent(pow(1 + monthly, 12) - 1),
  );
}

/// A percent from a fraction, to one decimal (0.317244 becomes 31.7).
double _percent(num fraction) => (fraction * 100 * 10).round() / 10;

/// One Installment Plan's terms, as the engine takes them (ADR 0038). All
/// amounts are in the principal's currency's smallest unit.
final class InstallmentTerms {
  const InstallmentTerms({
    required this.principal,
    required this.method,
    required this.rateBp,
    required this.months,
    this.rateBasis = RateBasis.annual,
  });

  final Money principal;

  /// How the cost is charged.
  final FinancingMethod method;

  /// The quoted rate in basis points (hundredths of a percent): 18% is 1800,
  /// 8.45% is 845. 0 to [maxRateBp].
  final int rateBp;

  /// How many monthly Installments the plan has, 1 to
  /// [maxInstallmentMonths].
  final int months;

  /// What [rateBp] is quoted against. Read for [FinancingMethod.flat] and
  /// [FinancingMethod.reducing]; a commission method's rate is always a
  /// one-time fraction of the principal, so this is ignored for one.
  final RateBasis rateBasis;
}

/// One Installment Plan's schedule worked out from its terms, with the True
/// Cost (ADR 0038). All amounts are in the principal's currency's smallest
/// unit.
final class InstallmentSchedule {
  const InstallmentSchedule({
    required this.amounts,
    required this.total,
    required this.interest,
    required this.commission,
    required this.trueCostPercent,
    required this.trueCostEffectivePercent,
  });

  /// What each Installment is, in order. The last one carries any rounding
  /// remainder.
  final List<Money> amounts;

  /// Everything the plan costs: principal plus interest plus commission.
  final Money total;

  /// What the plan costs besides the principal and the commission: interest.
  final Money interest;

  /// A commission charged once and separately ([FinancingMethod
  /// .upfrontCommission]) or inside the financed balance
  /// ([FinancingMethod.financedCommission]); zero for flat and reducing.
  final Money commission;

  /// The nominal annual True Cost (twelve times the monthly rate), rounded to
  /// one decimal — the headline (ADR 0038). Zero for a 0% plan.
  final double trueCostPercent;

  /// The effective annual True Cost ((1 + monthly rate)¹² − 1), rounded to one
  /// decimal. Zero for a 0% plan.
  final double trueCostEffectivePercent;

  /// The usual Installment: the first one.
  Money get each => amounts.first;

  int get months => amounts.length;
}

/// Works out the schedule for [terms], throwing [ArgumentError] when they are
/// impossible (ADR 0038).
InstallmentSchedule installmentScheduleFor(InstallmentTerms terms) {
  final principal = terms.principal;
  final rateBp = terms.rateBp;
  final months = terms.months;
  if (principal.minorUnits <= 0) {
    throw ArgumentError.value(principal, 'principal', 'Must be above zero');
  }
  if (rateBp < 0 || rateBp > maxRateBp) {
    throw ArgumentError.value(rateBp, 'rateBp', 'Must be 0 to $maxRateBp');
  }
  if (months < 1 || months > maxInstallmentMonths) {
    throw ArgumentError.value(
      months,
      'months',
      'Must be 1 to $maxInstallmentMonths',
    );
  }
  final p = principal.minorUnits;
  late List<int> amounts;
  var commission = 0;
  switch (terms.method) {
    case FinancingMethod.flat:
      amounts = _flat(p, _annualRateBp(rateBp, terms.rateBasis), months);
    case FinancingMethod.reducing:
      final annual = _annualRateBp(rateBp, terms.rateBasis);
      amounts = annual > 0 ? _reducing(p, annual, months) : _splitEven(p, months);
    case FinancingMethod.upfrontCommission:
      commission = _commissionOf(p, rateBp);
      amounts = _splitEven(p, months);
    case FinancingMethod.financedCommission:
      commission = _commissionOf(p, rateBp);
      amounts = _splitEven(p + commission, months);
  }
  final sum = amounts.fold(0, (sum, a) => sum + a);
  // A financed commission already sits inside the Installments; an upfront
  // one is charged on top of them.
  final total = sum + (terms.method == FinancingMethod.upfrontCommission ? commission : 0);
  final flows = <TrueCostFlow>[
    TrueCostFlow(0, -p),
    for (var i = 0; i < amounts.length; i++) TrueCostFlow(i + 1, amounts[i]),
    // A commission is charged once, at the first period. Its real posting and
    // due dates arrive with the plan's policy (ADR 0038).
    if (commission != 0 && terms.method == FinancingMethod.upfrontCommission)
      TrueCostFlow(1, commission),
  ];
  final trueCost = solveTrueCost(flows);
  return InstallmentSchedule(
    amounts: [for (final a in amounts) Money(a, principal.currency)],
    total: Money(total, principal.currency),
    interest: Money(total - p - commission, principal.currency),
    commission: Money(commission, principal.currency),
    trueCostPercent: trueCost?.nominalPercent ?? 0,
    trueCostEffectivePercent: trueCost?.effectivePercent ?? 0,
  );
}

/// [principal] repaid over [months] by [method] at [rateBp] basis points
/// (hundredths of a percent: 18% is 1800, 8.45% is 845). A thin wrapper over
/// [installmentScheduleFor], so every existing caller keeps working and the
/// existing flat/reducing numbers are unchanged (ADR 0038).
InstallmentSchedule installmentSchedule({
  required Money principal,
  required int rateBp,
  required FinancingMethod method,
  required int months,
}) => installmentScheduleFor(
  InstallmentTerms(
    principal: principal,
    method: method,
    rateBp: rateBp,
    months: months,
  ),
);

/// [rateBp] as a yearly rate, read from [basis]. A one-time rate is not an
/// interest rate, so it is refused.
int _annualRateBp(int rateBp, RateBasis basis) => switch (basis) {
  RateBasis.annual => rateBp,
  RateBasis.monthly => rateBp * 12,
  RateBasis.oneTime => throw ArgumentError.value(
    basis,
    'rateBasis',
    'A one-time rate is not an interest rate',
  ),
};

/// A commission on [principal] at [rateBp], rounded half up: 895 at 8.45% is
/// 75.63.
int _commissionOf(int principal, int rateBp) =>
    _roundDiv(BigInt.from(principal) * BigInt.from(rateBp), BigInt.from(10000));

/// Flat: interest on the whole principal for the whole period, split evenly;
/// the last Installment carries the rounding remainder.
List<int> _flat(int principal, int annualRateBp, int months) {
  // principal * (annualRateBp / 10000) * (months / 12)
  //   = principal * annualRateBp * months / 120000.
  final interest = _roundDiv(
    BigInt.from(principal) * BigInt.from(annualRateBp) * BigInt.from(months),
    BigInt.from(120000),
  );
  return _splitEven(principal + interest, months);
}

/// Reducing: equal monthly payments on the balance still owed, with the last
/// one clearing whatever is left. The monthly rate is annualRateBp / 120000.
List<int> _reducing(int principal, int annualRateBp, int months) {
  final b = BigInt.from(120000);
  final q = b + BigInt.from(annualRateBp);
  final qn = q.pow(months);
  final bn = b.pow(months);
  // payment = P * a * q^n / (b * (q^n - b^n))
  final payment = _roundDiv(
    BigInt.from(principal) * BigInt.from(annualRateBp) * qn,
    b * (qn - bn),
  );
  final amounts = <int>[];
  var balance = principal;
  for (var k = 1; k <= months; k++) {
    final interest = _roundDiv(BigInt.from(balance) * BigInt.from(annualRateBp), b);
    final pay = k == months
        ? balance + interest
        : (payment < balance + interest ? payment : balance + interest);
    amounts.add(pay);
    balance -= pay - interest;
  }
  return amounts;
}

/// [amount] in [parts] equal shares, each rounded half up, with the last
/// absorbing the remainder so the shares sum to [amount] exactly and none is
/// negative (ADR 0038). 895 over 6 is 149.17 × 5 + 149.15.
List<int> _splitEven(int amount, int parts) {
  var base = _roundDiv(BigInt.from(amount), BigInt.from(parts));
  // A safety net for a very small amount over many parts, where rounding the
  // share up would overshoot: take the floor so the last share stays at least
  // the others and never negative. It does not fire for the plans we ship.
  if (base * (parts - 1) > amount) base = amount ~/ parts;
  final last = amount - base * (parts - 1);
  return [for (var i = 0; i < parts - 1; i++) base, last];
}

/// [numerator] over [denominator], rounded half up (both non-negative).
int _roundDiv(BigInt numerator, BigInt denominator) =>
    ((numerator * BigInt.two + denominator) ~/ (denominator * BigInt.two))
        .toInt();

/// The due date of Installment [index] (0 is [firstDue]). Months are added
/// from [firstDue], clamping to a shorter month's last day (ADR 0023, 0038).
CalendarDay installmentDueDate(CalendarDay firstDue, int index) {
  if (index < 0) throw ArgumentError.value(index, 'index');
  final months = firstDue.year * 12 + (firstDue.month - 1) + index;
  return CalendarDay.clamped(months ~/ 12, months % 12 + 1, firstDue.day);
}

/// Reads a quoted rate typed by the user ("18", "17.5", "150", "0",
/// Arabic-Indic digits) into basis points (hundredths of a percent), or null
/// when it is not a number from 0 to 400 with at most two decimals.
int? parseRateBp(String input) {
  final text = input
      .trim()
      .replaceAll('٫', '.')
      .replaceAll('٬', '')
      .replaceAllMapped(
        RegExp('[٠-٩]'),
        (m) => '${m[0]!.codeUnitAt(0) - 0x0660}',
      );
  final m = RegExp(r'^(\d{1,3})(?:\.(\d{0,2}))?$').firstMatch(text);
  if (m == null) return null;
  final whole = int.parse(m[1]!);
  final fraction = (m[2] ?? '').padRight(2, '0');
  final bp = whole * 100 + int.parse(fraction);
  return bp >= 0 && bp <= maxRateBp ? bp : null;
}

/// [bp] basis points as a quoted rate: "18", "17.5", "150", "0".
String formatRateBp(int bp) {
  final whole = bp ~/ 100;
  final fraction = bp % 100;
  if (fraction == 0) return '$whole';
  final two = fraction.toString().padLeft(2, '0');
  return '$whole.${two.endsWith('0') ? two.substring(0, 1) : two}';
}
