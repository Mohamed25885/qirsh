// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Qirsh';

  @override
  String get welcome => 'Welcome to Qirsh';

  @override
  String get defaultCurrency => 'Default Currency';

  @override
  String get language => 'Language';

  @override
  String get start => 'Start';

  @override
  String get cashWallet => 'Cash Wallet';

  @override
  String get logExpense => 'Log Expense';

  @override
  String get amount => 'Amount';

  @override
  String get amountInvalid => 'Enter an amount above zero';

  @override
  String get category => 'Category';

  @override
  String get paidDate => 'Paid Date';

  @override
  String get save => 'Save';

  @override
  String categoryName(String key) {
    String _temp0 = intl.Intl.selectLogic(key, {
      'food': 'Food',
      'transport': 'Transport',
      'lodging': 'Lodging',
      'shopping': 'Shopping',
      'bills': 'Bills',
      'other': 'Other',
    });
    return '$_temp0';
  }
}
