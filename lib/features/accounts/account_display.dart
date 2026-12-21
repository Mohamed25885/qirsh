import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/database.dart';
import '../../domain/account.dart';
import '../../core/digits.dart';
import '../../core/format_money.dart';
import '../../core/widgets/account_sheet.dart';

export '../../core/widgets/account_sheet.dart' show accountIcon;
export '../../core/widgets/account_sheet.dart' show accountPickerName;

/// What the user sees as the Account's name. A Cash Wallet has none of its
/// own, so it reads "Cash" (its title once it has one, ADR 0036).
String accountName(BuildContext context, Account account) =>
    accountPickerName(context, account);

/// "Visa ••4521" for a Credit Card with a last 4, else the Account's name.
/// The last 4 always runs left to right (docs/design/theme.md).
String accountWithCard(
  BuildContext context,
  WidgetRef ref,
  Account account,
) {
  final name = accountPickerName(context, account);
  final last4 = account.last4;
  if (account.type != AccountType.creditCard || last4 == null) return name;
  return '$name $ltrIsolateStart••${ref.digits(last4)}$ltrIsolateEnd';
}

/// A day of the month the way it is said: "20th" in English. The number is
/// in [digits]; the suffix is a translation, empty in Arabic (ordinalSt...).
String dayOfMonthLabel(
  BuildContext context,
  int day,
  String Function(String) digits,
) {
  final suffix = day % 100 >= 11 && day % 100 <= 13
      ? context.tr('ordinalTh')
      : switch (day % 10) {
          1 => context.tr('ordinalSt'),
          2 => context.tr('ordinalNd'),
          3 => context.tr('ordinalRd'),
          _ => context.tr('ordinalTh'),
        };
  return '${digits('$day')}$suffix';
}
