import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_day.dart';
import '../../core/format_money.dart';
import '../../core/number_marks.dart';
import '../../core/widgets/picker_sheet.dart';
import '../../domain/calendar_day.dart';
import '../../domain/money.dart';
import '../../domain/trip.dart';

/// "Wed, Dec 16 – Sat, Jan 9", to the day it was ended if that was earlier;
/// "From Wed, Dec 16" with no last day.
String tripDates(BuildContext context, WidgetRef ref, Trip trip) {
  final locale = Localizations.localeOf(context).toLanguageTag();
  String day(CalendarDay d) => formatDay(
    DateTime(d.year, d.month, d.day),
    locale,
    arabicIndicDigits: ref.arabicIndic,
  );
  final last = trip.lastDay;
  return last == null
      ? context.tr('tripFrom', args: [day(trip.start)])
      : '${day(trip.start)} – ${day(last)}';
}

/// "Day 4 of 25", or "Day 4" with no last day.
String tripDayText(BuildContext context, WidgetRef ref, Trip trip, int day) =>
    ref.digits(
      trip.days == null
          ? context.tr('dayNumber', args: ['$day'])
          : context.tr('tripDayOf', args: ['$day', '${trip.days}']),
    );

/// "Wed, Dec 16 – Sat, Jan 9 · USD 1,500", or "USD 40 a day" without a Trip
/// Budget.
String tripLine(BuildContext context, WidgetRef ref, Trip trip) {
  String money(Money m) => moneyShortLine(
    m,
    Localizations.localeOf(context).toLanguageTag(),
    arabicIndic: ref.arabicIndic,
    marks: ref.marks,
  );
  final budget = trip.budget;
  return [
    tripDates(context, ref, trip),
    budget == null
        ? context.tr('perDay', args: [money(trip.dailyBudget!)])
        : money(budget),
  ].join(' · ');
}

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
