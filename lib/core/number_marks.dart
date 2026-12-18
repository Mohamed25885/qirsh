import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/money.dart';
import 'format_money.dart';
import '../domain/number_marks.dart';
import 'device_preferences.dart';
import 'money_input_formatter.dart';

/// The Number format the user chose: Default, "," or "." (ADR 0030). A
/// Device preference kept on this phone next to the digits (ADR 0011).
final numberMarksProvider =
    AsyncNotifierProvider<PhonePreference<NumberMarks>, NumberMarks>(
      () => PhonePreference(
        'numberMarks',
        NumberMarks.standard,
        decode: NumberMarks.byName,
        encode: (marks) => marks.name,
      ),
    );

extension NumberMarksRef on WidgetRef {
  /// The Number format, for building a screen.
  NumberMarks get marks =>
      watch(numberMarksProvider).value ?? NumberMarks.standard;

  /// The Number format, for a callback (a validator, a tap).
  NumberMarks get marksNow =>
      read(numberMarksProvider).value ?? NumberMarks.standard;

  /// Reads an amount typed in a field under the Number format; for a
  /// validator or a tap, not for build.
  Money? parseMoney(String text, String currency) =>
      Money.tryParse(text, currency, marks: marksNow);

  /// [money] as a field is filled with it: grouped, in its own currency's
  /// style under the Number format, no sign.
  String amountText(Money money) {
    final style = marksNow.resolve(money.currency);
    return groupedAmount(plainAmount(money, marks: style), marks: style);
  }

  /// The formatter a money field of [currency] carries.
  MoneyInputFormatter moneyFormatter(String currency) =>
      MoneyInputFormatter.of(marks, currency);
}
