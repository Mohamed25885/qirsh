import 'package:intl/intl.dart';

import '../domain/calendar_day.dart';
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

/// [month]'s name, with the year unless it is [now]'s: `December`, or
/// `December 2025`.
String formatMonth(
  CalendarDay month,
  String locale, {
  required CalendarDay now,
  bool arabicIndicDigits = false,
}) {
  final text =
      ((month.year == now.year
                ? DateFormat.LLLL(locale)
                : DateFormat.yMMMM(locale))
            ..useNativeDigits = false)
          .format(DateTime(month.year, month.month));
  return arabicIndicDigits ? toArabicIndic(text) : text;
}

/// [first] to [last], such as `Dec 19–25` or `Nov 28 – Dec 4`.
String formatDaySpan(
  CalendarDay first,
  CalendarDay last,
  String locale, {
  bool arabicIndicDigits = false,
}) {
  String day(CalendarDay d) =>
      formatShortDay(DateTime(d.year, d.month, d.day), locale);
  final text = first.month == last.month
      ? day(first).replaceFirst('${first.day}', '${first.day}–${last.day}')
      : '${day(first)} – ${day(last)}';
  return arabicIndicDigits
      ? text.replaceAllMapped(RegExp('[0-9]+'), (m) => toArabicIndic(m[0]!))
      : text;
}

/// [day] without the weekday, such as `Dec 15`, for a line that says where a
/// value comes from; with [year] when it may be another one's.
String formatShortDay(
  DateTime day,
  String locale, {
  bool year = false,
  bool arabicIndicDigits = false,
}) {
  final text =
      ((year ? DateFormat.yMMMd(locale) : DateFormat.MMMd(locale))
            ..useNativeDigits = false)
          .format(day);
  return arabicIndicDigits
      ? text.replaceAllMapped(RegExp('[0-9]+'), (m) => toArabicIndic(m[0]!))
      : text;
}
