import 'number_marks.dart';

/// An amount of money: an integer count of the currency's smallest unit plus
/// its ISO 4217 code. There is no floating-point money anywhere (ADR 0005).
final class Money {
  Money(this.minorUnits, this.currency) {
    if (!_decimals.containsKey(currency)) {
      throw ArgumentError.value(currency, 'currency', 'Not an ISO 4217 code');
    }
  }

  final int minorUnits;
  final String currency;

  /// Every ISO 4217 currency Qirsh accepts, sorted by code.
  static final List<String> currencies = _decimals.keys.toList()..sort();

  /// How many decimal places [currency] has, e.g. 2 for EGP, 0 for VND.
  static int decimalsOf(String currency) => _decimals[currency]!;

  /// The minor units in one whole unit of [currency]: 100 for EGP, 1 for VND.
  static int unitOf(String currency) {
    var unit = 1;
    for (var i = 0; i < decimalsOf(currency); i++) {
      unit *= 10;
    }
    return unit;
  }

  /// Rounded to whole units, half away from zero: for an "about" (≈), not a
  /// figure to add up.
  Money get rounded {
    final unit = unitOf(currency);
    final whole = (minorUnits.abs() + unit ~/ 2) ~/ unit * unit;
    return Money(minorUnits < 0 ? -whole : whole, currency);
  }

  /// [text] with Arabic-Indic digits and the Arabic marks `٫` (decimal) and
  /// `٬` (thousands) turned into their Western `0-9`, `.` (decimal) and `,`
  /// (thousands). With [marks] `dot` a typed `.` groups and `,` is the
  /// decimal, so they swap first; the Arabic marks mean the same whatever
  /// [marks] is.
  static String normaliseDigits(
    String text, {
    NumberMarks marks = NumberMarks.standard,
  }) =>
      (marks == NumberMarks.dot
              ? text.replaceAllMapped(
                  RegExp('[.,]'),
                  (m) => m[0] == '.' ? ',' : '.',
                )
              : text)
          .replaceAll(arabicDecimalMark, '.')
          .replaceAll(arabicGroupMark, ',')
          .replaceAllMapped(
            RegExp('[٠-٩]'),
            (m) => '${m[0]!.codeUnitAt(0) - 0x0660}',
          );

  /// Reads a positive amount the user typed, or returns null if it isn't one.
  ///
  /// [marks] is the Number format setting, resolved for [currency]: in the
  /// comma style `.` is the only decimal point and a comma only groups
  /// thousands, in groups of three (`1,000.50`); in the dot style it is the
  /// other way round (`1.000,50`), so `1.000` is one thousand there and one
  /// elsewhere. Arabic-Indic digits and the Arabic marks `٫`
  /// (decimal) and `٬` (thousands) are accepted. More decimals than
  /// [currency] has, or a number too big to store, give null.
  static Money? tryParse(
    String input,
    String currency, {
    NumberMarks marks = NumberMarks.standard,
  }) {
    final decimals = _decimals[currency];
    if (decimals == null) return null;
    final normalised = normaliseDigits(
      input.trim(),
      marks: marks.resolve(currency),
    );
    final match = RegExp(r'^(\d{1,3}(?:,\d{3})+|\d+)(?:\.(\d*))?$')
        .firstMatch(normalised);
    if (match == null) return null;
    final fraction = match[2] ?? '';
    if (fraction.length > decimals) return null;
    final minor = int.tryParse(
      match[1]!.replaceAll(',', '') + fraction.padRight(decimals, '0'),
    );
    return minor != null && minor > 0 ? Money(minor, currency) : null;
  }

  Money operator -() => Money(-minorUnits, currency);

  @override
  bool operator ==(Object other) =>
      other is Money &&
      other.minorUnits == minorUnits &&
      other.currency == currency;

  @override
  int get hashCode => Object.hash(minorUnits, currency);

  @override
  String toString() => 'Money($minorUnits $currency)';
}

/// ISO 4217 active currencies (fund codes left out) and their minor-unit
/// exponents, from the ISO 4217 list as of 2026.
final Map<String, int> _decimals = {
  for (final c in _zero.split(' ')) c: 0,
  for (final c in _two.split(' ')) c: 2,
  for (final c in _three.split(' ')) c: 3,
};

const _zero = 'BIF CLP DJF GNF ISK JPY KMF KRW PYG RWF UGX VND VUV XAF XOF XPF';
const _three = 'BHD IQD JOD KWD LYD OMR TND';
const _two =
    'AED AFN ALL AMD AOA ARS AUD AWG AZN BAM BBD BDT BMD BND BOB BRL BSD BTN '
    'BWP BYN BZD CAD CDF CHF CNY COP CRC CUP CVE CZK DKK DOP DZD EGP ERN ETB '
    'EUR FJD FKP GBP GEL GHS GIP GMD GTQ GYD HKD HNL HTG HUF IDR ILS INR IRR '
    'JMD KES KGS KHR KPW KYD KZT LAK LBP LKR LRD LSL MAD MDL MGA MKD MMK MNT '
    'MOP MRU MUR MVR MWK MXN MYR MZN NAD NGN NIO NOK NPR NZD PAB PEN PGK PHP '
    'PKR PLN QAR RON RSD RUB SAR SBD SCR SDG SEK SGD SHP SLE SOS SRD SSP STN '
    'SVC SYP SZL THB TJS TMT TOP TRY TTD TWD TZS UAH USD UYU UZS VED VES WST '
    'XCD XCG YER ZAR ZMW ZWG';
