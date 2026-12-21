import 'package:intl/intl.dart';

import 'digits.dart';

/// [day] for display in [locale], such as `Sat, Dec 12`, with Western digits
/// by default, Arabic included (docs/design/theme.md). With [year] when it
/// may be an old one, such as a Backup's.
String formatDay(
  DateTime day,
  String locale, {
  bool year = false,
  bool arabicIndicDigits = false,
}) {
  final text =
      ((year ? DateFormat.yMMMEd(locale) : DateFormat.MMMEd(locale))
            ..useNativeDigits = false)
          .format(day);
  // Only the digits: a date's commas are words' punctuation, not separators.
  return arabicIndicDigits
      ? text.replaceAllMapped(RegExp('[0-9]+'), (m) => toArabicIndic(m[0]!))
      : text;
}

/// [day] without the weekday, such as `Dec 15`, for a line that says where a
/// value comes from.
String formatShortDay(
  DateTime day,
  String locale, {
  bool arabicIndicDigits = false,
}) {
  final text = (DateFormat.MMMd(locale)..useNativeDigits = false).format(day);
  return arabicIndicDigits
      ? text.replaceAllMapped(RegExp('[0-9]+'), (m) => toArabicIndic(m[0]!))
      : text;
}
