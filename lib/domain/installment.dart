import 'calendar_day.dart';
import 'money.dart';

/// How an Installment Plan's quoted rate is charged (GLOSSARY).
enum RateType {
  /// Interest on the whole principal for the whole period.
  flat,

  /// Interest on what is still owed each month.
  reducing,
}

/// The most a quoted rate can be, in basis points (100%).
const maxRateBp = 10000;

/// The most Installments a plan may have.
const maxInstallmentMonths = 360;

/// One Installment Plan's schedule worked out from its terms, with the True
/// Cost (ADR 0038). All amounts are in the principal's currency's smallest
/// unit; the True Cost is an annual percentage rate (nominal, twelve times
/// the monthly rate that makes the Installments equal the principal).
final class InstallmentSchedule {
  const InstallmentSchedule({
    required this.amounts,
    required this.total,
    required this.interest,
    required this.trueCostPercent,
  });

  /// What each Installment is, in order. The last one carries any rounding
  /// remainder.
  final List<Money> amounts;

  /// Everything the plan costs: principal plus interest.
  final Money total;

  /// What the plan costs besides the principal.
  final Money interest;

  /// The real yearly cost, as a percent (31.7 for the canvas's 18% flat over
  /// 12 months), rounded to one decimal. Zero for a 0% plan.
  final double trueCostPercent;

  /// The usual Installment: the first one.
  Money get each => amounts.first;

  int get months => amounts.length;
}

/// [principal] repaid over [months] at [rateBp] basis points (hundredths of a
/// percent: 18% is 1800), charged [rateType]. Throws [ArgumentError] when
/// the terms are impossible.
InstallmentSchedule installmentSchedule({
  required Money principal,
  required int rateBp,
  required RateType rateType,
  required int months,
}) {
  if (principal.minorUnits <= 0) {
    throw ArgumentError.value(principal, 'principal', 'Must be above zero');
  }
  if (rateBp < 0 || rateBp > maxRateBp) {
    throw ArgumentError.value(rateBp, 'rateBp', 'Must be 0 to $maxRateBp');
  }
  if (months < 1 || months > maxInstallmentMonths) {
    throw ArgumentError.value(months, 'months', 'Must be 1 to $maxInstallmentMonths');
  }
  final p = principal.minorUnits;
  final amounts = rateType == RateType.reducing && rateBp > 0
      ? _reducing(p, rateBp, months)
      : _flat(p, rateBp, months);
  final total = amounts.fold(0, (sum, a) => sum + a);
  final interest = total - p;
  return InstallmentSchedule(
    amounts: [for (final a in amounts) Money(a, principal.currency)],
    total: Money(total, principal.currency),
    interest: Money(interest, principal.currency),
    trueCostPercent: _trueCostPercent(p, amounts),
  );
}

/// Flat: interest on the whole principal for the whole period, split evenly;
/// the last Installment carries the rounding remainder.
List<int> _flat(int principal, int rateBp, int months) {
  // principal * (rateBp / 10000) * (months / 12) = principal * rateBp * months / 120000.
  final interest = _roundDiv(
    BigInt.from(principal) * BigInt.from(rateBp) * BigInt.from(months),
    BigInt.from(120000),
  );
  final total = principal + interest;
  final base = total ~/ months;
  final last = total - base * (months - 1);
  return [for (var i = 0; i < months - 1; i++) base, last];
}

/// Reducing: equal monthly payments on the balance still owed, with the last
/// one clearing whatever is left. The monthly rate is rateBp / 120000.
List<int> _reducing(int principal, int rateBp, int months) {
  final b = BigInt.from(120000);
  final q = b + BigInt.from(rateBp);
  final qn = q.pow(months);
  final bn = b.pow(months);
  // payment = P * a * q^n / (b * (q^n - b^n))
  final payment = _roundDiv(
    BigInt.from(principal) * BigInt.from(rateBp) * qn,
    b * (qn - bn),
  );
  final amounts = <int>[];
  var balance = principal;
  for (var k = 1; k <= months; k++) {
    final interest = _roundDiv(BigInt.from(balance) * BigInt.from(rateBp), b);
    final pay = k == months
        ? balance + interest
        : (payment < balance + interest ? payment : balance + interest);
    amounts.add(pay);
    balance -= pay - interest;
  }
  return amounts;
}

/// [numerator] over [denominator], rounded half up (both non-negative).
int _roundDiv(BigInt numerator, BigInt denominator) =>
    ((numerator * BigInt.two + denominator) ~/ (denominator * BigInt.two))
        .toInt();

/// The annual True Cost: twelve times the monthly rate at which the
/// Installments' present value equals the principal (the nominal annual
/// rate), in percent to one decimal. Zero when there is no interest.
double _trueCostPercent(int principal, List<int> amounts) {
  double npv(double rate) {
    var sum = 0.0;
    var discount = 1.0;
    for (final a in amounts) {
      discount *= 1 + rate;
      sum += a / discount;
    }
    return sum - principal;
  }

  if (npv(0) <= 0) return 0;
  var lo = 0.0, hi = 1.0;
  for (var i = 0; i < 100; i++) {
    final mid = (lo + hi) / 2;
    if (npv(mid) > 0) {
      lo = mid;
    } else {
      hi = mid;
    }
  }
  final monthly = (lo + hi) / 2;
  return ((monthly * 12 * 100) * 10).round() / 10;
}

/// The due date of Installment [index] (0 is [firstDue]). Months are added
/// from [firstDue], clamping to a shorter month's last day (ADR 0023, 0038).
CalendarDay installmentDueDate(CalendarDay firstDue, int index) {
  if (index < 0) throw ArgumentError.value(index, 'index');
  final months = firstDue.year * 12 + (firstDue.month - 1) + index;
  return CalendarDay.clamped(months ~/ 12, months % 12 + 1, firstDue.day);
}

/// Reads a quoted rate typed by the user ("18", "17.5", "0", Arabic-Indic
/// digits) into basis points (hundredths of a percent), or null when it is
/// not a number from 0 to 100 with at most two decimals.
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

/// [bp] basis points as a quoted rate: "18", "17.5", "0".
String formatRateBp(int bp) {
  final whole = bp ~/ 100;
  final fraction = bp % 100;
  if (fraction == 0) return '$whole';
  final two = fraction.toString().padLeft(2, '0');
  return '$whole.${two.endsWith('0') ? two.substring(0, 1) : two}';
}
