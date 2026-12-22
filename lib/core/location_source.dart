import 'package:flutter/foundation.dart';
import 'package:flutter_timezone/flutter_timezone.dart';

import '../domain/local_time.dart';

/// Where the phone is, as far as it says without a location permission
/// (ADR 0012). Tests use a fake.
abstract interface class LocationSource {
  /// The phone's IANA time zone, or null when it can't tell.
  Future<String?> timeZone();
}

class PhoneLocationSource implements LocationSource {
  const PhoneLocationSource();

  @override
  Future<String?> timeZone() async {
    try {
      final zone = (await FlutterTimezone.getLocalTimezone()).identifier;
      return isTimeZone(zone) ? zone : null;
    } on Object catch (e) {
      // An Entry without a Local Time is fine; one that can't be saved isn't.
      debugPrint('Time zone unknown: $e');
      return null;
    }
  }
}
