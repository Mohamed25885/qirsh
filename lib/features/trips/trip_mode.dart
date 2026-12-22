import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/device_preferences.dart';
import '../../domain/trip.dart';
import 'trips_providers.dart';

/// The Trip whose Trip Mode is paused, by id, or empty. Kept on this phone
/// (ADR 0011), so the app opens in Home Mode until the user goes back.
final pausedTripProvider =
    AsyncNotifierProvider<PhonePreference<String>, String>(
      () => PhonePreference(
        'pausedTrip',
        '',
        decode: (saved) => saved is String ? saved : null,
        encode: (id) => id,
      ),
    );

/// The Trip that Home Mode is shown over until the app closes, by id.
class _HomeOver extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String? id) => state = id;
}

final _homeOverProvider = NotifierProvider<_HomeOver, String?>(_HomeOver.new);

/// The Trip that Trip Mode shows in place of Home: today's, unless the user
/// went to Home Mode or paused it. Another Trip starts in Trip Mode again.
final tripModeProvider = Provider<Trip?>((ref) {
  final trip = ref.watch(activeTripProvider);
  return trip == null ||
          trip.id == ref.watch(_homeOverProvider) ||
          trip.id == ref.watch(pausedTripProvider).value
      ? null
      : trip;
});

/// Trip Mode's Home button: Home Mode, until the app is opened again.
void showHomeMode(WidgetRef ref, Trip trip) =>
    ref.read(_homeOverProvider.notifier).set(trip.id);

/// Home Mode until the user goes back to the Trip themselves.
Future<void> pauseTripMode(WidgetRef ref, Trip trip) =>
    ref.read(pausedTripProvider.notifier).set(trip.id);

/// Home's Trip pill: back to Trip Mode, paused or not.
Future<void> showTripMode(WidgetRef ref) async {
  ref.read(_homeOverProvider.notifier).set(null);
  if (ref.read(pausedTripProvider).value != '') {
    await ref.read(pausedTripProvider.notifier).set('');
  }
}
