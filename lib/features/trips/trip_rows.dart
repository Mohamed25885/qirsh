import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/rows.dart';
import '../../domain/calendar_day.dart';
import '../../domain/trip.dart';
import 'trip_text.dart';

/// The Trip and One-off rows of an Entry form's details; none until there is
/// a Trip. [onOneOff] is null where a One-off makes no sense: anything but an
/// Expense of the Trip's own days.
List<Widget> tripRows(
  BuildContext context, {
  required List<Trip> trips,
  required String? tripId,
  required ValueChanged<String?> onTrip,
  required bool oneOff,
  required ValueChanged<bool>? onOneOff,
}) => [
  if (trips.isNotEmpty)
    NavRow(
      key: const Key('entryTrip'),
      title: context.tr('trip'),
      subtitle:
          trips.where((t) => t.id == tripId).firstOrNull?.name ??
          context.tr('noTrip'),
      onTap: () async {
        final picked = await showTripPicker(context, trips, tripId);
        if (picked != null) onTrip(picked.value);
      },
    ),
  if (onOneOff != null)
    ToggleRow(
      key: const Key('oneOff'),
      title: context.tr('oneOff'),
      subtitle: context.tr('oneOffSub'),
      value: oneOff,
      onChanged: onOneOff,
    ),
];

/// Whether an Expense of [day] can be a One-off of Trip [tripId]; one paid
/// before it starts is a Pre-trip Expense already.
bool canBeOneOff(List<Trip> trips, String? tripId, CalendarDay day) =>
    trips.any((t) => t.id == tripId && t.start <= day);
