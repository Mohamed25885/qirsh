import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/calendar_day.dart';
import '../domain/rate.dart';

/// No source could give a rate: offline, an unknown currency, or a bad answer.
class RateUnavailableException implements Exception {
  const RateUnavailableException();

  @override
  String toString() => 'RateUnavailableException';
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
}

const _timeout = Duration(seconds: 8);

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
    final version = day?.toString() ?? 'latest';
    final from = base.toLowerCase();
    for (final url in [
      'https://cdn.jsdelivr.net/npm/@fawazahmed0/currency-api@$version/v1/currencies/$from.json',
      'https://$version.currency-api.pages.dev/v1/currencies/$from.json',
    ]) {
      try {
        final response = await _client.get(Uri.parse(url)).timeout(_timeout);
        if (response.statusCode != 200) continue;
        final value = (jsonDecode(response.body) as Map)[from] as Map;
        // A JSON number's own text is kept, not a double's maths (ADR 0017).
        final rate = Rate.tryParse('${value[quote.toLowerCase()]}');
        if (rate != null) return rate;
      } catch (_) {
        continue; // offline, timed out, bad JSON or a cast error: try the next host
      }
    }
    throw const RateUnavailableException();
  }
}

/// Frankfurter v2: one pair per request.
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
    try {
      final response = await _client.get(url).timeout(_timeout);
      if (response.statusCode == 200) {
        final list = jsonDecode(response.body) as List;
        final rate = Rate.tryParse('${(list.first as Map)['rate']}');
        if (rate != null) return rate;
      }
    } catch (_) {
      // fall through: offline, timed out, or an empty or odd answer
    }
    throw const RateUnavailableException();
  }
}
