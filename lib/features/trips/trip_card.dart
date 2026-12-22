import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/device_preferences.dart';
import '../../core/digits.dart';
import '../../core/format_money.dart';
import '../../core/motion/page_route.dart';
import '../../domain/entry_item.dart';
import '../budgets/budgets_providers.dart';
import '../entries/entries_providers.dart';
import 'end_trip_screen.dart';
import 'trip_mode.dart';
import 'trip_screen.dart';
import 'trip_text.dart';
import 'trips_providers.dart';

/// On Home: "Vietnam · Day 4" while a Trip is active, the way back to Trip
/// Mode; else the one that is over with cash left to deal with; else a card
/// for the next one, "Vietnam starts in 3 days" (canvas `Main`), unless the
/// user turned that card off in Settings.
class HomeTrip extends ConsumerWidget {
  const HomeTrip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(activeTripProvider);
    final over = active == null ? ref.watch(tripToEndProvider) : null;
    final showNext = ref.watch(upcomingTripCardProvider).value ?? true;
    final trip =
        active ?? over ?? (showNext ? ref.watch(nextTripProvider) : null);
    if (trip == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final today = ref.watch(currentMonthDayProvider);
    final name = isolate(trip.name);
    final tagged = [
      for (final e in ref.watch(entryItemsProvider).value ?? <EntryItem>[])
        if (e.tripId == trip.id && e.paidDate < trip.start) e,
    ].length;
    final title = active != null
        ? context.tr(
            'tripDay',
            args: [name, ref.digits('${trip.start.daysUntil(today) + 1}')],
          )
        : over != null
        ? context.tr('tripIsOver', args: [name])
        : ref.digits(
            context.plural(
              'tripStartsIn',
              today.daysUntil(trip.start),
              namedArgs: {'name': name},
            ),
          );
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Material(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(active != null ? 28 : 16),
        child: InkWell(
          key: const Key('homeTrip'),
          borderRadius: BorderRadius.circular(active != null ? 28 : 16),
          onTap: active != null
              ? () => showTripMode(ref)
              : over != null
              ? () => openEndTrip(context, over)
              : () => Navigator.of(context).push(
                  MotionPageRoute<void>(
                    builder: (_) => TripScreen(tripId: trip.id),
                  ),
                ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Icon(Icons.flight_takeoff, size: 20, color: scheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.bodyLarge!.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (active == null)
                        Text(
                          over != null
                              ? context.tr('tripCashLeft')
                              : [
                                  tripLine(context, ref, trip),
                                  if (tagged > 0)
                                    ref.digits(
                                      context.plural('preTripCount', tagged),
                                    ),
                                ].join(' · '),
                          style: theme.textTheme.bodySmall!.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
