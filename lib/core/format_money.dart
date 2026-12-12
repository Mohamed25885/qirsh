import 'package:intl/intl.dart';

import '../domain/money.dart';

/// [money] for display in [locale]: the code first, as in `EGP 394.70` and
/// `-EGP 12.50`. Integer maths only, so
/// no amount is ever rounded through a double (ADR 0005).
///
/// The text is a left-to-right isolate (U+2066 ... U+2069), so in Arabic the
/// sign and the code never move to the other side (docs/design/theme.md).
String formatMoney(Money money, String locale) {
  final decimals = Money.decimalsOf(money.currency);
  final format = NumberFormat.decimalPattern(locale);
  final symbols = format.symbols;
  var unit = 1;
  for (var i = 0; i < decimals; i++) {
    unit *= 10;
  }
  final abs = money.minorUnits.abs();
  final whole = format.format(abs ~/ unit);
  final fraction = decimals == 0
      ? ''
      : '${symbols.DECIMAL_SEP}${(abs % unit).toString().padLeft(decimals, '0')}';
  final sign = money.minorUnits < 0 ? '-' : '';
  return '\u2066$sign${money.currency} $whole$fraction\u2069';
}
