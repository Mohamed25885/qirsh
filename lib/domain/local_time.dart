/// The time of day an Entry happened, and the IANA time zone it happened in,
/// such as 02:14 in Asia/Ho_Chi_Minh (ADR 0012).
final class LocalTime {
  LocalTime(this.hour, this.minute, this.zone) {
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59 || zone.isEmpty) {
      throw ArgumentError('Not a local time: $hour:$minute in $zone');
    }
  }

  /// Reads what [clock] wrote; null when either part is missing or no time.
  static LocalTime? tryParse(String? clock, String? zone) {
    final m = RegExp(r'^([01]\d|2[0-3]):([0-5]\d)$').firstMatch(clock ?? '');
    return m == null || zone == null || zone.isEmpty
        ? null
        : LocalTime(int.parse(m[1]!), int.parse(m[2]!), zone);
  }

  final int hour;
  final int minute;
  final String zone;

  /// `02:14`.
  String get clock => clockText(hour, minute);

  @override
  bool operator ==(Object other) =>
      other is LocalTime &&
      other.hour == hour &&
      other.minute == minute &&
      other.zone == zone;

  @override
  int get hashCode => Object.hash(hour, minute, zone);

  @override
  String toString() => '$clock $zone';
}

/// `02:14`.
String clockText(int hour, int minute) =>
    '${'$hour'.padLeft(2, '0')}:${'$minute'.padLeft(2, '0')}';
