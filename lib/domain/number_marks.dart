/// Which marks write a number: the Number format setting (ADR 0030). A Device
/// preference, never synced.
enum NumberMarks {
  /// The Default: each currency its own way (see [resolve]). Written as
  /// "1,000.50" unless the currency's habit is the other.
  standard,

  /// "1,000.50" for every currency, chosen on purpose.
  comma,

  /// "1.000,50" for every currency: the marks swapped.
  dot;

  /// The style a number of [currency] is written and read in under this
  /// setting: the setting itself when it is forced, and under Default the
  /// currency's own habit.
  NumberMarks resolve(String currency) => this != standard
      ? this
      : _dotStyleCurrencies.contains(currency)
      ? dot
      : standard;

  /// The mark between the whole part and the cents.
  String get decimal => this == dot ? ',' : '.';

  /// The mark between groups of three digits.
  String get group => this == dot ? '.' : ',';

  static NumberMarks? byName(Object? name) =>
      values.where((m) => m.name == name).firstOrNull;
}

// shortcut: a currency's habit differs by country (EUR is "1.000,50" in Spain
// and Germany, "1 000,50" in France), so the table picks the most common
// style; upgrade it if a country-by-currency choice is ever wanted.
const _dotStyleCurrencies = {
  'EUR', 'IDR', 'VND', 'TRY', 'BRL', 'ARS', 'CLP', 'COP', 'DKK', //
};

/// The Arabic decimal mark, which means a decimal under every [NumberMarks].
const arabicDecimalMark = '٫';

/// The Arabic thousands mark, which means grouping under every [NumberMarks].
const arabicGroupMark = '٬';
