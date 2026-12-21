import 'money.dart';

// Exchange rates are kept exactly, as a decimal, and never as a double that
// gets reused in maths (ADR 0017).

/// How an Entry's Day's Rate came to be.
enum RateKind {
  /// Fetched for the Entry's Paid Date, or found cached for that very date.
  fetched,

  /// The best cached rate for another date, because none could be fetched.
  stale,

  /// Typed by the user.
  manual,

  /// An Exchange's own rate: what it received over what it sent.
  implied,
}

/// An exchange rate: how many units of one currency one unit of another buys,
/// such as 30.93 for USD to EGP. A positive decimal, kept exactly.
final class Rate {
  Rate._(this._units, this._scale);

  // The value is _units / 10^_scale, with no trailing zeros in _units.
  final BigInt _units;
  final int _scale;

  static const _maxDigits = 40;
  static const _maxScale = 30;

  /// Reads a positive decimal such as `30.93`, `0.0000395` or `3.95e-5` (the
  /// last is what a JSON number may print as). Arabic-Indic digits and `٫`
  /// are accepted. Anything else, zero, or a number too big or too precise
  /// gives null.
  static Rate? tryParse(String input) {
    final text = input
        .trim()
        .replaceAll('٫', '.')
        .replaceAllMapped(
          RegExp('[٠-٩]'),
          (m) => '${m[0]!.codeUnitAt(0) - 0x0660}',
        );
    final m = RegExp(r'^(\d+)(?:\.(\d+))?(?:[eE]([+-]?\d{1,3}))?$')
        .firstMatch(text);
    if (m == null) return null;
    final fraction = m[2] ?? '';
    var units = BigInt.parse('${m[1]}$fraction');
    var scale = fraction.length - (int.tryParse(m[3] ?? '0') ?? 0);
    return _make(units, scale);
  }

  static Rate? _make(BigInt units, int scale) {
    if (units <= BigInt.zero) return null;
    if (scale < 0) {
      units *= BigInt.from(10).pow(-scale);
      scale = 0;
    }
    final ten = BigInt.from(10);
    while (scale > 0 && units % ten == BigInt.zero) {
      units ~/= ten;
      scale--;
    }
    if (scale > _maxScale || units.toString().length > _maxDigits) return null;
    return Rate._(units, scale);
  }

  /// The rate an Exchange implies: [received] over [sent], in major units,
  /// rounded half up to 10 significant digits.
  static Rate implied(Money sent, Money received) {
    if (sent.minorUnits <= 0 || received.minorUnits <= 0) {
      throw ArgumentError('An Exchange needs positive amounts');
    }
    final ten = BigInt.from(10);
    final num =
        BigInt.from(received.minorUnits) *
        ten.pow(Money.decimalsOf(sent.currency));
    final den =
        BigInt.from(sent.minorUnits) *
        ten.pow(Money.decimalsOf(received.currency));
    for (var scale = 0; scale <= _maxScale; scale++) {
      final scaled = num * ten.pow(scale);
      if (scaled ~/ den >= ten.pow(9)) {
        final q = (scaled * BigInt.two + den) ~/ (den * BigInt.two);
        return _make(q, scale)!;
      }
    }
    throw ArgumentError('Rate out of range');
  }

  /// [from] in the currency [to] at this rate, rounded once to [to]'s smallest
  /// unit, half away from zero (ADR 0017).
  Money convert(Money from, String to) {
    final ten = BigInt.from(10);
    final num =
        BigInt.from(from.minorUnits) * _units * ten.pow(Money.decimalsOf(to));
    final den = ten.pow(_scale + Money.decimalsOf(from.currency));
    final twice = num.abs() * BigInt.two + den;
    final q = twice ~/ (den * BigInt.two);
    return Money((num.isNegative ? -q : q).toInt(), to);
  }

  /// The plain decimal, never an exponent: what is stored.
  @override
  String toString() {
    final digits = _units.toString().padLeft(_scale + 1, '0');
    if (_scale == 0) return digits;
    return '${digits.substring(0, digits.length - _scale)}.'
        '${digits.substring(digits.length - _scale)}';
  }

  @override
  bool operator ==(Object other) =>
      other is Rate && other._units == _units && other._scale == _scale;

  @override
  int get hashCode => Object.hash(_units, _scale);

  /// The rate the other way round, rounded half up to 10 significant digits
  /// (an exact decimal's inverse is rarely exact). Used when a rate is shown
  /// and fetched as the quote currency against the one being converted.
  Rate inverse() {
    final ten = BigInt.from(10);
    final num = ten.pow(_scale);
    final den = _units;
    for (var scale = 0; scale <= _maxScale; scale++) {
      final scaled = num * ten.pow(scale);
      if (scaled ~/ den >= ten.pow(9)) {
        final q = (scaled * BigInt.two + den) ~/ (den * BigInt.two);
        return _make(q, scale)!;
      }
    }
    throw ArgumentError('Rate out of range');
  }
}

/// The Day's Rate kept on an Entry: [rate] converts the Entry's currency into
/// [to] (ADR 0004).
final class DayRate {
  const DayRate(this.rate, this.to, this.kind);

  final Rate rate;
  final String to;
  final RateKind kind;
}
