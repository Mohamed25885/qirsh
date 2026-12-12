import 'package:intl/intl.dart';

/// [day] for display in [locale], such as `Sat, Dec 12`, always with Western
/// digits, Arabic included (docs/design/theme.md).
String formatDay(DateTime day, String locale) =>
    (DateFormat.MMMEd(locale)..useNativeDigits = false).format(day);
