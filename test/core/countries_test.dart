import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/core/countries.dart';
import 'package:qirsh/core/location_source.dart';
import 'package:qirsh/core/time_zones.dart';

/// The country the phone is in (ADR 0012).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const network = MethodChannel('qirsh/location');
  const zone = MethodChannel('flutter_timezone');
  tearDown(() {
    messenger.setMockMethodCallHandler(network, null);
    messenger.setMockMethodCallHandler(zone, null);
  });

  void phone({Object? net, required String at}) {
    messenger.setMockMethodCallHandler(network, (_) async => net);
    messenger.setMockMethodCallHandler(
      zone,
      (_) async => {'identifier': at, 'localizedName': null, 'locale': null},
    );
  }

  test('the network says, and roaming beats the time zone', () async {
    phone(net: 'vn', at: 'Africa/Cairo');
    expect(await const PhoneLocationSource().country(), 'VN');
  });

  test('without a network the time zone does', () async {
    phone(net: '', at: 'Asia/Ho_Chi_Minh');
    expect(await const PhoneLocationSource().country(), 'VN');
    phone(at: 'Asia/Saigon');
    expect(await const PhoneLocationSource().country(), 'VN');
    // An iPhone has no such channel.
    messenger.setMockMethodCallHandler(network, null);
    expect(await const PhoneLocationSource().country(), 'VN');
    phone(at: 'Etc/UTC');
    expect(await const PhoneLocationSource().country(), isNull);
  });

  test('home is the SIM card\'s country, wherever the phone is', () async {
    messenger.setMockMethodCallHandler(
      network,
      (call) async => call.method == 'homeCountry' ? 'eg' : 'us',
    );
    expect(await const PhoneLocationSource().homeCountry(), 'EG');
    messenger.setMockMethodCallHandler(network, (_) async => '');
    expect(await const PhoneLocationSource().homeCountry(), isNull);
    messenger.setMockMethodCallHandler(network, null);
    expect(await const PhoneLocationSource().homeCountry(), isNull);
  });

  test('every place to pick has a country, and a country a currency', () {
    for (final z in timeZones) {
      final country = countryOfTimeZone(z);
      if (z.startsWith('Antarctica/')) continue;
      expect(country, isNotNull, reason: z);
      expect(currencyOfCountry(country!), isNotNull, reason: z);
    }
    expect(currencyOfCountry('VN'), 'VND');
    expect(currencyOfCountry('HR'), 'EUR');
    expect(countryName('VN', 'ar'), 'فيتنام');
  });
}
