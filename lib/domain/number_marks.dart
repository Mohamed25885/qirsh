/// Which marks write a number: the Number format setting (ADR 0030). A Device
/// preference, never synced.
enum NumberMarks {
  /// "1,000.50" for every currency. The default.
  standard,

  /// "1,000.50", chosen on purpose. Behaves like [standard] today, but stays
  /// a separate value so the default can change without moving anyone.
  comma,

  /// "1.000,50": the marks swapped.
  dot;

  /// The mark between the whole part and the cents.
  String get decimal => this == dot ? ',' : '.';

  /// The mark between groups of three digits.
  String get group => this == dot ? '.' : ',';

  static NumberMarks? byName(Object? name) =>
      values.where((m) => m.name == name).firstOrNull;
}

/// The Arabic decimal mark, which means a decimal under every [NumberMarks].
const arabicDecimalMark = '٫';

/// The Arabic thousands mark, which means grouping under every [NumberMarks].
const arabicGroupMark = '٬';
