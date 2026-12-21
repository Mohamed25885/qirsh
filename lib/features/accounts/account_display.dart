import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/database.dart';
import '../../core/widgets/account_sheet.dart';

export '../../core/widgets/account_sheet.dart' show accountIcon;
export '../../core/widgets/account_sheet.dart' show accountPickerName;

/// What the user sees as the Account's name. A Cash Wallet has none of its
/// own, so it reads "Cash" (its title once it has one, ADR 0036).
String accountName(BuildContext context, Account account) =>
    accountPickerName(context, account);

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
