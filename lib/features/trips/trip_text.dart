import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_day.dart';
import '../../core/format_money.dart';
import '../../core/number_marks.dart';
import '../../core/widgets/picker_sheet.dart';
import '../../domain/calendar_day.dart';
import '../../domain/trip.dart';

/// "Wed, Dec 16 – Sat, Jan 9", to the day it was ended if that was earlier.
String tripDates(BuildContext context, WidgetRef ref, Trip trip) {
  final locale = Localizations.localeOf(context).toLanguageTag();
  String day(CalendarDay d) => formatDay(
    DateTime(d.year, d.month, d.day),
    locale,
    arabicIndicDigits: ref.arabicIndic,
  );
  return '${day(trip.start)} – ${day(trip.lastDay)}';
}

/// "Wed, Dec 16 – Sat, Jan 9 · USD 1,500".
String tripLine(BuildContext context, WidgetRef ref, Trip trip) =>
    '${tripDates(context, ref, trip)} · ${moneyShortLine(trip.budget, Localizations.localeOf(context).toLanguageTag(), arabicIndic: ref.arabicIndic, marks: ref.marks)}';

/// Picks the Trip an Entry is on, or none; null when closed without picking.
Future<({String? value})?> showTripPicker(
  BuildContext context,
  List<Trip> trips,
  String? selected,
) => showPickerSheet<String?>(
  context,
  title: context.tr('trip'),
  selected: selected,
  options: [
    (value: null, label: context.tr('noTrip'), leading: null),
    // The latest first: it is most likely the one meant.
    for (final t in trips.reversed) (value: t.id, label: t.name, leading: null),
  ],
);
