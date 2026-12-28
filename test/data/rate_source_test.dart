import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:qirsh/data/rate_source.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/rate.dart';

class _Fake implements RateSource {
  _Fake(this.result);
  final Rate? result;
  final calls = <String>[];

  @override
  Future<Rate> fetch({
    required String base,
    required String quote,
    CalendarDay? day,
  }) async {
    calls.add('$base>$quote@$day');
    if (result == null) throw const RateUnavailableException();
    return result!;
  }

  @override
  Future<Map<String, Rate>> fetchAll(String base) async => {
    'EGP': await fetch(base: base, quote: 'all'),
  };
}

void main() {
  final day = CalendarDay(2024, 3, 6);

  group('FallbackRateSource', () {
    test('uses the first source and does not touch the second', () async {
      final a = _Fake(Rate.tryParse('30.93'));
      final b = _Fake(Rate.tryParse('30.901'));
      final rate = await FallbackRateSource([a, b])
          .fetch(base: 'USD', quote: 'EGP', day: day);
      expect(rate.toString(), '30.93');
      expect(b.calls, isEmpty);
    });

    test('falls back to the second when the first fails', () async {
      final a = _Fake(null);
      final b = _Fake(Rate.tryParse('30.901'));
      final rate = await FallbackRateSource([a, b])
          .fetch(base: 'USD', quote: 'EGP');
      expect(rate.toString(), '30.901');
      expect(a.calls, ['USD>EGP@null']);
    });

    test('fails when every source fails', () async {
      await expectLater(
        FallbackRateSource([_Fake(null), _Fake(null)])
            .fetch(base: 'USD', quote: 'EGP'),
        throwsA(isA<RateUnavailableException>()),
      );
    });
  });

  group('FawazahmedRateSource', () {
    test('reads the quote of a dated file, keeping its digits', () async {
      late Uri asked;
      final client = MockClient((req) async {
        asked = req.url;
        return http.Response(
          jsonEncode({
            'date': '2024-03-06',
            'usd': {'egp': 30.93, 'vnd': 24650.5, 'btc': 3.95e-5},
          }),
          200,
        );
      });
      final source = FawazahmedRateSource(client);
      final rate = await source.fetch(base: 'USD', quote: 'EGP', day: day);
      expect(rate.toString(), '30.93');
      expect(asked.path, endsWith('@2024-03-06/v1/currencies/usd.json'));
      expect(
        (await source.fetch(base: 'USD', quote: 'BTC', day: day)).toString(),
        '0.0000395',
      );
    });

    test('asks for latest without a day', () async {
      late Uri asked;
      final client = MockClient((req) async {
        asked = req.url;
        return http.Response(
          jsonEncode({
            'usd': {'egp': 54.2},
          }),
          200,
        );
      });
      await FawazahmedRateSource(client).fetch(base: 'USD', quote: 'EGP');
      expect(asked.path, contains('@latest/'));
    });

    test('tries the mirror when the first host fails', () async {
      final hosts = <String>[];
      final client = MockClient((req) async {
        hosts.add(req.url.host);
        return req.url.host.contains('jsdelivr')
            ? http.Response('nope', 500)
            : http.Response(
                jsonEncode({
                  'usd': {'egp': 30.93},
                }),
                200,
              );
      });
      final rate = await FawazahmedRateSource(client)
          .fetch(base: 'USD', quote: 'EGP', day: day);
      expect(rate.toString(), '30.93');
      expect(hosts.length, 2);
    });

    test(
      'an unknown quote, bad JSON or a network error is unavailable',
      () async {
        for (final client in [
          MockClient((_) async => http.Response(jsonEncode({'usd': {}}), 200)),
          MockClient((_) async => http.Response('<html>', 200)),
          MockClient((_) async => throw http.ClientException('offline')),
        ]) {
          await expectLater(
            FawazahmedRateSource(client).fetch(base: 'USD', quote: 'EGP'),
            throwsA(isA<RateUnavailableException>()),
          );
        }
      },
    );
  });

  group('FrankfurterRateSource', () {
    test('reads the rate of a dated request', () async {
      late Uri asked;
      final client = MockClient((req) async {
        asked = req.url;
        return http.Response(
          jsonEncode([
            {
              'date': '2024-03-06',
              'base': 'USD',
              'quote': 'EGP',
              'rate': 30.901,
            },
          ]),
          200,
        );
      });
      final rate = await FrankfurterRateSource(client)
          .fetch(base: 'USD', quote: 'EGP', day: day);
      expect(rate.toString(), '30.901');
      expect(asked.queryParameters, {
        'base': 'USD',
        'quotes': 'EGP',
        'date': '2024-03-06',
      });
    });

    test('an empty answer is unavailable', () async {
      final client = MockClient((_) async => http.Response('[]', 200));
      await expectLater(
        FrankfurterRateSource(client).fetch(base: 'USD', quote: 'EGP'),
        throwsA(isA<RateUnavailableException>()),
      );
    });
  });

  group('errors', () {
    test('network failures are unavailable, for both sources', () async {
      for (final error in <Object>[
        const SocketException('offline'),
        TimeoutException('slow'),
        const FormatException('bad'),
      ]) {
        final client = MockClient((_) async => throw error);
        for (final source in [
          FawazahmedRateSource(client),
          FrankfurterRateSource(client),
        ]) {
          await expectLater(
            source.fetch(base: 'USD', quote: 'EGP'),
            throwsA(isA<RateUnavailableException>()),
          );
        }
      }
    });

    test('a programming error is not swallowed', () async {
      final client = MockClient((_) async => throw StateError('bug'));
      await expectLater(
        FrankfurterRateSource(client).fetch(base: 'USD', quote: 'EGP'),
        throwsStateError,
      );
      await expectLater(
        FawazahmedRateSource(client).fetch(base: 'USD', quote: 'EGP'),
        throwsStateError,
      );
    });
  });

  group('fetchAll', () {
    test('falls back to the second source', () async {
      final b = _Fake(Rate.tryParse('30.901'));
      final rates = await FallbackRateSource([_Fake(null), b]).fetchAll('USD');
      expect(rates['EGP'].toString(), '30.901');
      await expectLater(
        FallbackRateSource([_Fake(null)]).fetchAll('USD'),
        throwsA(isA<RateUnavailableException>()),
      );
    });

    test(
      'fawazahmed0: one request, known currencies only, bad ones left out',
      () async {
        final urls = <String>[];
        final rates = await FawazahmedRateSource(
          MockClient((r) async {
            urls.add('${r.url}');
            return http.Response(
              '{"date":"2026-12-28","egp":{"egp":1,"usd":0.0185,"btc":3.8e-7,'
              '"kwd":0,"vnd":479.49}}',
              200,
            );
          }),
        ).fetchAll('EGP');
        expect(urls, [
          'https://cdn.jsdelivr.net/npm/@fawazahmed0/currency-api@latest/v1/currencies/egp.json',
        ]);
        expect(rates.map((c, r) => MapEntry(c, '$r')), {
          'USD': '0.0185',
          'VND': '479.49',
        });
      },
    );

    test('Frankfurter: one request, known currencies only', () async {
      final urls = <String>[];
      final rates = await FrankfurterRateSource(
        MockClient((r) async {
          urls.add('${r.url}');
          return http.Response(
            '[{"date":"2026-12-28","base":"EGP","quote":"AAVE","rate":0.0002},'
            '{"date":"2026-12-28","base":"EGP","quote":"USD","rate":0.0185}]',
            200,
          );
        }),
      ).fetchAll('EGP');
      expect(urls, ['https://api.frankfurter.dev/v2/rates?base=EGP']);
      expect(rates.map((c, r) => MapEntry(c, '$r')), {'USD': '0.0185'});
    });

    test('an answer with no rates is unavailable', () async {
      for (final body in ['{}', '[]', '{"egp":{}}', '[1]', 'x']) {
        final client = MockClient((_) async => http.Response(body, 200));
        for (final source in [
          FawazahmedRateSource(client),
          FrankfurterRateSource(client),
        ]) {
          await expectLater(
            source.fetchAll('EGP'),
            throwsA(isA<RateUnavailableException>()),
          );
        }
      }
    });
  });
}
