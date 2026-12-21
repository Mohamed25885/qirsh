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

  /// The node of the records every phone starts with, such as the built-in
  /// Categories.
  static const seedNode = 'seed';

  /// The stamp of those records, and of a Pending Entry the app makes by
  /// itself. It is older than any other, so whatever the user did wins.
  static final seed = const Hlc(0, 0, seedNode).toString();

  /// The device that made a stamp in its stored text form.
  static String nodeOf(String stamp) =>
      stamp.substring(stamp.indexOf('Z') + '-0000-'.length + 1);

  /// The time a stamp in its stored text form was made.
  static DateTime? timeOf(String stamp) =>
      DateTime.tryParse(stamp.substring(0, stamp.indexOf('Z') + 1));

  @override
  String toString() =>
      '${DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true).toIso8601String()}'
      '-${counter.toRadixString(16).padLeft(4, '0')}-$node';
}

/// Hands out increasing [Hlc] stamps for this device.
class HlcClock {
  HlcClock({required this.node, required this._now});

  final String node;
  final DateTime Function() _now;
  Hlc? _last;

  /// The wall clock this one runs on.
  DateTime get now => _now();

  /// Makes every later stamp newer than [stamp], one from the database or
  /// another device: a change made after it must win over it.
  void observe(String stamp) {
    final time = Hlc.timeOf(stamp)!.millisecondsSinceEpoch;
    final last = _last;
    if (last != null && last.toString().compareTo(stamp) >= 0) return;
    // The next millisecond, as this node's own stamp may sort before
    // [stamp]'s at the same time and counter.
    _last = Hlc(time + 1, 0, node);
  }

  /// A new stamp in its stored text form.
  String stamp() => tick().toString();

  Hlc tick() {
    final wall = _now().millisecondsSinceEpoch;
    final last = _last;
    final next = last == null || wall > last.millis
        ? Hlc(wall, 0, node)
        : last.counter == 0xFFFF
        ? Hlc(last.millis + 1, 0, node)
        : Hlc(last.millis, last.counter + 1, node);
    return _last = next;
  }
}
