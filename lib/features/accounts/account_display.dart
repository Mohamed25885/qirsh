import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/database.dart';
import '../../domain/account.dart';

IconData accountIcon(AccountType type) => switch (type) {
  AccountType.cashWallet => Icons.payments_outlined,
  AccountType.bankAccount => Icons.account_balance_outlined,
  AccountType.creditCard => Icons.credit_card_outlined,
};

/// What the user sees as the Account's name. A Cash Wallet has none of its
/// own, so it is told apart by its currency.
String accountName(BuildContext context, Account account) =>
    account.name ?? '${context.tr('cashWallet')} · ${account.currency}';

/// A day of the month the way it is said: "20th" in English, the number in
/// [digits] otherwise.
String dayOfMonthLabel(
  String language,
  int day,
  String Function(String) digits,
) {
  if (language != 'en') return digits('$day');
  final suffix = day % 100 >= 11 && day % 100 <= 13
      ? 'th'
      : switch (day % 10) {
          1 => 'st',
          2 => 'nd',
          3 => 'rd',
          _ => 'th',
        };
  return '$day$suffix';
}
