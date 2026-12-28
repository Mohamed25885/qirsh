import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:http/http.dart' as http;

import '../domain/calendar_day.dart';
import '../domain/money.dart';
import '../domain/rate.dart';

/// No source could give a rate: offline, an unknown currency, or a bad answer.
class RateUnavailableException implements Exception {
  /// [from] and [to] name the missing rate when it is known.
  const RateUnavailableException({this.from, this.to});

  final String? from;
  final String? to;

  @override
  String toString() => 'RateUnavailableException($from>$to)';
}

/// Where rates come from (ADR 0002). Tests use a fake; the app uses
/// [FallbackRateSource]. A Worker can be slotted in later by implementing it.
abstract interface class RateSource {
  /// How many [quote] one [base] buys on [day], or the latest rate when [day]
  /// is null. Throws [RateUnavailableException] when it can't say.
  Future<Rate> fetch({
    required String base,
    required String quote,
    CalendarDay? day,
  });

  /// The latest rates of one [base] into every currency Qirsh knows, in one
  /// request: what the currency list shows. A currency with no usable rate is
  /// left out. Throws [RateUnavailableException] when there is none at all.
  Future<Map<String, Rate>> fetchAll(String base);
}

/// The usable rates among [values], by currency.
Map<String, Rate>? _known(String base, Map<String, Object?> values) {
  final rates = {
    for (final code in Money.currencies)
      if (code != base) code: ?Rate.tryParse('${values[code]}'),
  };
  return rates.isEmpty ? null : rates;
}

const _timeout = Duration(seconds: 8);

/// GETs [url] and reads a rate, or many, out of the JSON with [read]. Null means
/// unavailable: offline, timed out, a bad status or bad JSON, which are
/// logged. Anything else is a bug and is left to surface.
Future<T?> _get<T extends Object>(
  http.Client client,
  Uri url,
  T? Function(Object? json) read,
) async {
  try {
    final response = await client.get(url).timeout(_timeout);
    if (response.statusCode != 200) {
      debugPrint('Rate source $url answered ${response.statusCode}');
      return null;
    }
    return read(jsonDecode(response.body));
  } on SocketException catch (e) {
    debugPrint('Rate source $url unreachable: $e');
  } on http.ClientException catch (e) {
    debugPrint('Rate source $url failed: $e');
  } on TimeoutException catch (e) {
    debugPrint('Rate source $url timed out: $e');
  } on FormatException catch (e) {
    debugPrint('Rate source $url sent bad JSON: $e');
  }
  return null;
}

/// Asks each source in turn and returns the first answer.
class FallbackRateSource implements RateSource {
  FallbackRateSource(this.sources);

  final List<RateSource> sources;

  @override
  Future<Rate> fetch({
    required String base,
    required String quote,
    CalendarDay? day,
  }) async {
    for (final source in sources) {
      try {
        return await source.fetch(base: base, quote: quote, day: day);
      } on RateUnavailableException {
        continue;
      }
    }
    throw const RateUnavailableException();
  }

  @override
  Future<Map<String, Rate>> fetchAll(String base) async {
    for (final source in sources) {
      try {
        return await source.fetchAll(base);
      } on RateUnavailableException {
        continue;
      }
    }
    throw const RateUnavailableException();
  }
}

/// fawazahmed0/exchange-api: static JSON on two CDN hosts, one file per base
/// currency and date, CC0 and with no key. Its README asks clients to try the
/// second host when the first fails.
class FawazahmedRateSource implements RateSource {
  FawazahmedRateSource(this._client);

  final http.Client _client;

  @override
  Future<Rate> fetch({
    required String base,
    required String quote,
    CalendarDay? day,
  }) async {
    final rate = await _read(
      base,
      day?.toString() ?? 'latest',
      // A JSON number's own text is kept, not a double's maths (ADR 0017).
      (values) => Rate.tryParse('${values[quote.toLowerCase()]}'),
    );
    if (rate != null) return rate;
    throw const RateUnavailableException();
  }

  @override
  Future<Map<String, Rate>> fetchAll(String base) async {
    final rates = await _read(
      base,
      'latest',
      (values) => _known(base, {
        for (final MapEntry(:key, :value) in values.entries)
          '$key'.toUpperCase(): value,
      }),
    );
    if (rates != null) return rates;
    throw const RateUnavailableException();
  }

  /// [read] of [base]'s file, from the first host that has a good one.
  Future<T?> _read<T extends Object>(
    String base,
    String version,
    T? Function(Map<Object?, Object?> values) read,
  ) async {
    final from = base.toLowerCase();
    for (final url in [
      'https://cdn.jsdelivr.net/npm/@fawazahmed0/currency-api@$version/v1/currencies/$from.json',
      'https://$version.currency-api.pages.dev/v1/currencies/$from.json',
    ]) {
      final found = await _get(_client, Uri.parse(url), (json) {
        final values = json is Map ? json[from] : null;
        return values is Map ? read(values) : null;
      });
      if (found != null) return found;
    }
    return null;
  }
}

/// Frankfurter v2: one pair per request, or every quote when none is named.
class FrankfurterRateSource implements RateSource {
  FrankfurterRateSource(this._client);

  final http.Client _client;

  @override
  Future<Rate> fetch({
    required String base,
    required String quote,
    CalendarDay? day,
  }) async {
    final url = Uri.https('api.frankfurter.dev', '/v2/rates', {
      'base': base,
      'quotes': quote,
      if (day != null) 'date': day.toString(),
    });
    final rate = await _get(_client, url, (json) {
      final first = json is List && json.isNotEmpty ? json.first : null;
      return first is Map ? Rate.tryParse('${first['rate']}') : null;
    });
    if (rate != null) return rate;
    throw const RateUnavailableException();
  }

  @override
  Future<Map<String, Rate>> fetchAll(String base) async {
    final url = Uri.https('api.frankfurter.dev', '/v2/rates', {'base': base});
    final rates = await _get(
      _client,
      url,
      (json) => json is! List
          ? null
          : _known(base, {
              for (final row in json)
                if (row is Map) '${row['quote']}': row['rate'],
            }),
    );
    if (rates != null) return rates;
    throw const RateUnavailableException();
  }
}
