import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/motion/page_route.dart';
import '../../core/widgets/rows.dart';
import '../../core/widgets/widgets.dart';
import '../../domain/trip.dart';
import '../budgets/budgets_providers.dart';
import '../entries/entries_feed.dart';
import 'trip_form_screen.dart';
import 'trip_screen.dart';
import 'trip_text.dart';
import 'trips_providers.dart';

/// Every Trip: today's, the ones to come and the Past Trips.
class TripsScreen extends ConsumerWidget {
  const TripsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trips = ref.watch(tripsProvider).value ?? [];
    final today = ref.watch(currentMonthDayProvider);
    void open(Widget screen) =>
        Navigator.of(context)
            .push(MotionPageRoute<void>(builder: (_) => screen));
    final groups = <(String, List<Trip>)>[
      (
        'tripNow',
        [
          for (final t in trips)
            if (t.covers(today)) t,
        ],
      ),
      (
        'upcoming',
        [
          for (final t in trips)
            if (t.start > today && !t.isPast(today)) t,
        ],
      ),
      (
        'pastTrips',
        [
          for (final t in trips.reversed)
            if (t.isPast(today)) t,
        ],
      ),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('trips')),
        actions: [
          IconButton(
            key: const Key('newTrip'),
            tooltip: context.tr('newTrip'),
            icon: const Icon(Icons.add),
            onPressed: () => open(const TripFormScreen()),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          if (trips.isEmpty) emptyNote(context, 'noTrips'),
          for (final (caption, group) in groups)
            if (group.isNotEmpty) ...[
              SectionCaption(context.tr(caption)),
              InsetGroupedRows(
                children: [
                  for (final t in group)
                    NavRow(
                      key: Key('trip.${t.id}'),
                      icon: Icons.flight_outlined,
                      title: t.name,
                      subtitle: tripLine(context, ref, t),
                      onTap: () => open(TripScreen(tripId: t.id)),
                    ),
                ],
              ),
            ],
        ],
      ),
    );
  }
}
