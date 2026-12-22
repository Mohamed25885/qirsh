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

  /// The ISO code of the country the phone is from, wherever it is now, or
  /// null when it can't tell.
  Future<String?> homeCountry();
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
    if (await _ask('networkCountry') case final network?) return network;
    final zone = await timeZone();
    return zone == null ? null : countryOfTimeZone(zone);
  }

  /// The SIM card's country. An iPhone doesn't say.
  @override
  Future<String?> homeCountry() => _ask('homeCountry');

  static Future<String?> _ask(String method) async {
    try {
      final country = (await _channel.invokeMethod<String>(method))
          ?.trim()
          .toUpperCase();
      if (country != null && currencyOfCountry(country) != null) return country;
    } on MissingPluginException {
      // An iPhone has no such channel.
    } on PlatformException catch (e) {
      debugPrint('$method unknown: $e');
    }
    return null;
  }
}
