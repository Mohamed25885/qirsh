import '../domain/money.dart';
import '../domain/number_marks.dart';
import '../domain/rate.dart';
import 'digits.dart';

/// [whole] (digits only) grouped in thousands with [group].
String groupThousands(String whole, String group) =>
    whole.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => group);

/// [money]'s pieces for display: the sign, the code, the whole number and
/// the fraction with its decimal mark (empty for currencies without minor
/// units), written as [marks] says for the money's own currency (ADR 0030),
/// the same in every language. With [arabicIndic] the digits are
/// Arabic-Indic and the marks are always `٬` (group) and `٫` (decimal),
/// whatever the style, so they never read the other way round.
/// Integer maths only, so no amount is ever rounded
/// through a double (ADR 0005).
({String sign, String currency, String whole, String fraction}) moneyParts(
  Money money, {
  NumberMarks marks = NumberMarks.standard,
  bool arabicIndic = false,
}) {
  marks = marks.resolve(money.currency);
  final group = arabicIndic ? arabicGroupMark : marks.group;
  final point = arabicIndic ? arabicDecimalMark : marks.decimal;
  String shown(String text) => arabicIndic
      ? text.replaceAllMapped(RegExp('[0-9]'), (m) => toArabicIndic(m[0]!))
      : text;
  final decimals = Money.decimalsOf(money.currency);
  final unit = Money.unitOf(money.currency);
  final abs = money.minorUnits.abs();
  final whole = shown(groupThousands('${abs ~/ unit}', group));
  final fraction = decimals == 0
      ? ''
      : '$point${shown((abs % unit).toString().padLeft(decimals, '0'))}';
  return (
    sign: money.minorUnits < 0 ? '-' : '',
    currency: money.currency,
    whole: whole,
    fraction: fraction,
  );
}

/// Starts and ends a left-to-right isolate inside text of either direction.
const ltrIsolateStart = '\u2066', ltrIsolateEnd = '\u2069';

/// [money] as one left-to-right run, "EGP 38,900.00", for a sentence. No
/// sign: the words around it say which side of zero it is. [arabicIndic] is
/// the phone's digits setting (`ref.arabicIndic`).
String moneyLine(
  Money money,
  String locale, {
  bool arabicIndic = false,
  NumberMarks marks = NumberMarks.standard,
}) {
  final p = moneyParts(money, marks: marks, arabicIndic: arabicIndic);
  return '$ltrIsolateStart${p.currency} ${p.whole}${p.fraction}$ltrIsolateEnd';
}

/// [moneyLine] for a sentence: a whole amount drops its cents ("EGP 4,150"),
/// a part of one keeps them ("EGP 4,150.50").
String moneyShortLine(
  Money money,
  String locale, {
  bool arabicIndic = false,
  NumberMarks marks = NumberMarks.standard,
}) {
  final p = moneyParts(money, marks: marks, arabicIndic: arabicIndic);
  final decimals = Money.decimalsOf(money.currency);
  final unit = Money.unitOf(money.currency);
  final fraction = decimals > 0 && money.minorUnits % unit != 0
      ? p.fraction
      : '';
  return '$ltrIsolateStart${p.currency} ${p.whole}$fraction$ltrIsolateEnd';
}

/// [money]'s size for a calendar cell, with no code or sign: whole under a
/// thousand ("335"), else to a tenth of a thousand or a million ("1.3k",
/// "2m"). Something under half a unit still shows as "<1", never as nothing.
/// Integer maths, as [moneyParts].
String moneyCompact(
  Money money, {
  bool arabicIndic = false,
  NumberMarks marks = NumberMarks.standard,
}) {
  final unit = Money.unitOf(money.currency);
  final abs = money.minorUnits.abs();
  int rounded(int per) => (abs + per ~/ 2) ~/ per;
  final point = arabicIndic
      ? arabicDecimalMark
      : marks.resolve(money.currency).decimal;
  String shown(int n) => arabicIndic ? toArabicIndic('$n') : '$n';
  String tenths(int n, String suffix) =>
      '${shown(n ~/ 10)}${n % 10 == 0 ? '' : '$point${shown(n % 10)}'}$suffix';
  if (rounded(unit) < 1000) {
    final whole = rounded(unit);
    return whole == 0 && abs > 0 ? '<${shown(1)}' : shown(whole);
  }
  final thousands = rounded(unit * 100);
  return thousands < 10000
      ? tenths(thousands, 'k')
      : tenths(rounded(unit * 100000), 'm');
}

/// A whole amount's number for a sentence: grouped, with its cents only when
/// they are not zero, and no currency code ("1,500").
String moneyShortNumber(
  Money money, {
  bool arabicIndic = false,
  NumberMarks marks = NumberMarks.standard,
}) {
  final p = moneyParts(money, marks: marks, arabicIndic: arabicIndic);
  final decimals = Money.decimalsOf(money.currency);
  final unit = Money.unitOf(money.currency);
  final fraction = decimals > 0 && money.minorUnits % unit != 0
      ? p.fraction
      : '';
  return '${p.whole}$fraction';
}

/// [text] in a first-strong isolate, so a name the user typed (in either
/// script, or both) keeps its own direction and can't reorder the words
/// around it.
String isolate(String text) => '\u2068$text\u2069';

/// `1 USD = 54.2 EGP`, left to right in every language. [digits] turns the
/// numbers into the phone's digits (`ref.digits`).
String rateLine(
  String from,
  Rate rate,
  String to, {
  String Function(String) digits = _same,
}) =>
    '$ltrIsolateStart${digits('1')} $from = '
    '${digits(rate.toString())} $to$ltrIsolateEnd';

String _same(String s) => s;

/// `1 USD = EGP 49.30`: [from] bought [to] at [rate], in the money style
/// (the quote's code first, a rate of 1 or more to 2 decimals and a smaller
/// one to 4 significant digits, both rounded half up, the Number format's marks,
/// or Arabic-Indic digits and marks), as one left-to-right run.
String rateMoneyLine(
  String from,
  Rate rate,
  String to, {
  NumberMarks marks = NumberMarks.standard,
  bool arabicIndic = false,
}) {
  marks = marks.resolve(to);
  final (whole, fraction) = _roundedRate(rate);
  final group = arabicIndic ? arabicGroupMark : marks.group;
  final point = arabicIndic ? arabicDecimalMark : marks.decimal;
  String shown(String t) => arabicIndic
      ? t.replaceAllMapped(RegExp('[0-9]'), (m) => toArabicIndic(m[0]!))
      : t;
  return '$ltrIsolateStart${shown('1')} $from = $to '
      '${shown(groupThousands(whole, group))}$point${shown(fraction)}'
      '$ltrIsolateEnd';
}

/// [money] as plain digits with no grouping, such as `1200.00`: what an
/// amount field is filled with, and what [Money.tryParse] reads back.
String plainAmount(Money money, {NumberMarks marks = NumberMarks.standard}) {
  marks = marks.resolve(money.currency);
  final decimals = Money.decimalsOf(money.currency);
  final digits = money.minorUnits.abs().toString().padLeft(decimals + 1, '0');
  final cut = digits.length - decimals;
  return decimals == 0
      ? digits
      : '${digits.substring(0, cut)}${marks.decimal}${digits.substring(cut)}';
}

/// [text], an amount typed in a field, with its whole part grouped in
/// thousands ("50000.00" reads "50,000.00"), for when it is not being
/// edited (with [marks]). Anything that is not a plain amount comes back as
/// it was.
String groupedAmount(String text, {NumberMarks marks = NumberMarks.standard}) {
  final m = RegExp(
    '^(\\d+)(${RegExp.escape(marks.decimal)}\\d*)?\$',
  ).firstMatch(text.trim());
  if (m == null) return text;
  return '${groupThousands(m[1]!, marks.group)}${m[2] ?? ''}';
}

/// [rate] as (whole, fraction) text: 2 decimals from 1 up, else 4 significant
/// digits with trailing zeros trimmed down to 2 decimals. Integer maths only.
(String, String) _roundedRate(Rate rate) {
  final parts = rate.toString().split('.');
  final frac = parts.length > 1 ? parts[1] : '';
  final n = BigInt.parse('${parts[0]}$frac');
  final big = parts[0] != '0';
  final zeros = big
      ? 0
      : frac.length - frac.replaceFirst(RegExp('^0+'), '').length;
  final target = big ? 2 : zeros + 4;
  final ten = BigInt.from(10);
  final rounded = frac.length > target
      ? (n + BigInt.from(5) * ten.pow(frac.length - target - 1)) ~/
            ten.pow(frac.length - target)
      : n * ten.pow(target - frac.length);
  final text = rounded.toString().padLeft(target + 1, '0');
  var f = text.substring(text.length - target);
  if (!big) f = f.replaceFirst(RegExp(r'0+$'), '').padRight(2, '0');
  return (text.substring(0, text.length - target), f);
}
