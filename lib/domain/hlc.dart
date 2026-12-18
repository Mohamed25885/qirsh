/// A hybrid logical clock timestamp (ADR 0003).
///
/// Its string form sorts in time order, so Merge can compare stamps as text:
/// `2026-12-12T09:00:00.000Z-0001-<node>`.
final class Hlc {
  const Hlc(this.millis, this.counter, this.node);

  final int millis;
  final int counter;

  /// The device that made the stamp; breaks ties between devices.
  final String node;

  /// The time a stamp in its stored text form was made.
  static DateTime? timeOf(String stamp) =>
      DateTime.tryParse(stamp.substring(0, stamp.indexOf('Z') + 1));

  @override
  String toString() =>
      '${DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true).toIso8601String()}'
      '-${counter.toRadixString(16).padLeft(4, '0')}-$node';
}

/// Hands out increasing [Hlc] stamps for this device.
// shortcut: starts from the wall clock on each launch, so a clock set back
// across a restart could reuse old times; seed it from the newest stored stamp
// when Merge Import lands.
class HlcClock {
  HlcClock({required this.node, required this._now});

  final String node;
  final DateTime Function() _now;
  Hlc? _last;

  /// The wall clock this one runs on.
  DateTime get now => _now();

  /// A new stamp in its stored text form.
  String stamp() => tick().toString();

  Hlc tick() {
    final wall = _now().millisecondsSinceEpoch;
    final last = _last;
    final next = last == null || wall > last.millis
        ? Hlc(wall, 0, node)
        : Hlc(last.millis, last.counter + 1, node);
    if (next.counter > 0xFFFF) throw StateError('HLC counter overflow');
    return _last = next;
  }
}
