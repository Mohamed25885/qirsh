import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_timezone/flutter_timezone.dart';

import 'countries.dart';
import 'time_zones.dart';

/// Where the phone is, as far as it says without a location permission
/// (ADR 0012). Tests use a fake.
abstract interface class LocationSource {
  /// The phone's IANA time zone, or null when it can't tell.
  Future<String?> timeZone();

  /// The ISO code of the country the phone is in, or null when it can't tell.
  Future<String?> country();
}

class PhoneLocationSource implements LocationSource {
  const PhoneLocationSource();

  static const _channel = MethodChannel('qirsh/location');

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

  /// The mobile network's country, which follows a roaming SIM; without one
  /// (no SIM, or an iPhone, which no longer says), the time zone's.
  @override
  Future<String?> country() async {
    try {
      final network = (await _channel.invokeMethod<String>('networkCountry'))
          ?.trim()
          .toUpperCase();
      if (network != null && currencyOfCountry(network) != null) return network;
    } on MissingPluginException {
      // An iPhone: only the time zone says.
    } on PlatformException catch (e) {
      debugPrint('Network country unknown: $e');
    }
    final zone = await timeZone();
    return zone == null ? null : countryOfTimeZone(zone);
  }
}
