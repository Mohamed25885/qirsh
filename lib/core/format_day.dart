import 'package:intl/intl.dart';

import 'digits.dart';

/// [day] for display in [locale], such as `Sat, Dec 12`, with Western digits
/// by default, Arabic included (docs/design/theme.md).
String formatDay(
  DateTime day,
  String locale, {
  bool arabicIndicDigits = false,
}) {
  final text = (DateFormat.MMMEd(locale)..useNativeDigits = false).format(day);
  // Only the digits: a date's commas are words' punctuation, not separators.
  return arabicIndicDigits
      ? text.replaceAllMapped(RegExp('[0-9]+'), (m) => toArabicIndic(m[0]!))
      : text;
}
