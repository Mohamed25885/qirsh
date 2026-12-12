import 'package:intl/intl.dart';

import '../domain/money.dart';

/// [money] for display in [locale], e.g. `-12.50 EGP`. Integer maths only, so
/// no amount is ever rounded through a double (ADR 0005).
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
  final sign = money.minorUnits < 0 ? symbols.MINUS_SIGN : '';
  return '$sign$whole$fraction ${money.currency}';
}
