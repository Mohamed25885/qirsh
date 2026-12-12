import 'dart:math';

import 'package:intl/intl.dart';

import '../domain/money.dart';

/// [money] for display in [locale], e.g. `EGP -12.50`.
String formatMoney(Money money, String locale) {
  final decimals = Money.decimalsOf(money.currency);
  return NumberFormat.currency(
    locale: locale,
    name: money.currency,
    decimalDigits: decimals,
  ).format(money.minorUnits / pow(10, decimals));
}
