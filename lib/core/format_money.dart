import 'package:intl/intl.dart';

import '../domain/money.dart';
import 'digits.dart';

/// [money]'s pieces for display in [locale]: the sign, the code, the whole
/// number and the fraction with its decimal mark (empty for currencies
/// without minor units). Integer maths only, so no amount is ever rounded
/// through a double (ADR 0005).
({String sign, String currency, String whole, String fraction}) moneyParts(
  Money money,
  String locale, {
  bool arabicIndicDigits = false,
}) {
  final decimals = Money.decimalsOf(money.currency);
  final format = NumberFormat.decimalPattern(locale);
  var unit = 1;
  for (var i = 0; i < decimals; i++) {
    unit *= 10;
  }
  final abs = money.minorUnits.abs();
  var whole = format.format(abs ~/ unit);
  var fraction = decimals == 0
      ? ''
      : '${format.symbols.DECIMAL_SEP}${(abs % unit).toString().padLeft(decimals, '0')}';
  if (arabicIndicDigits) {
    whole = toArabicIndic(whole);
    fraction = toArabicIndic(fraction);
  }
  return (
    sign: money.minorUnits < 0 ? '-' : '',
    currency: money.currency,
    whole: whole,
    fraction: fraction,
  );
}

/// [money] for display in [locale]: the code first, as in `EGP 394.70` and
/// `-EGP 12.50`.
///
/// The text is a left-to-right isolate (U+2066 ... U+2069), so in Arabic the
/// sign and the code never move to the other side (docs/design/theme.md).
String formatMoney(
  Money money,
  String locale, {
  bool arabicIndicDigits = false,
}) {
  final p = moneyParts(money, locale, arabicIndicDigits: arabicIndicDigits);
  return '$ltrIsolateStart${p.sign}${p.currency} ${p.whole}${p.fraction}$ltrIsolateEnd';
}

/// Starts and ends a left-to-right isolate inside text of either direction.
const ltrIsolateStart = '\u2066', ltrIsolateEnd = '\u2069';
