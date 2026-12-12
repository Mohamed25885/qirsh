// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'قرش';

  @override
  String get welcome => 'مرحبًا بك في قرش';

  @override
  String get defaultCurrency => 'العملة الافتراضية';

  @override
  String get language => 'اللغة';

  @override
  String get start => 'ابدأ';

  @override
  String get cashWallet => 'محفظة نقدية';

  @override
  String get logExpense => 'تسجيل مصروف';

  @override
  String get amount => 'المبلغ';

  @override
  String get amountInvalid => 'أدخل مبلغًا أكبر من صفر';

  @override
  String get category => 'الفئة';

  @override
  String get paidDate => 'تاريخ الدفع';

  @override
  String get save => 'حفظ';

  @override
  String categoryName(String key) {
    String _temp0 = intl.Intl.selectLogic(key, {
      'food': 'طعام',
      'transport': 'مواصلات',
      'lodging': 'سكن',
      'shopping': 'تسوق',
      'bills': 'فواتير',
      'other': 'أخرى',
    });
    return '$_temp0';
  }
}
