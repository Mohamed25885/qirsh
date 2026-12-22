import 'package:timezone/data/latest_all.dart' as data;
import 'package:timezone/timezone.dart' as tz;

import 'calendar_day.dart';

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
  String get clock =>
      '${'$hour'.padLeft(2, '0')}:${'$minute'.padLeft(2, '0')}';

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

/// When an Entry happened: its Paid Date, and its Local Time if known. The
/// day is the calendar day in that time zone (ADR 0012).
final class LocalMoment {
  const LocalMoment(this.day, [this.time]);

  /// What the calendar and the clock said in [zone] at [instant].
  factory LocalMoment.at(DateTime instant, String zone) {
    final there = tz.TZDateTime.from(instant, _location(zone));
    return LocalMoment(
      CalendarDay.of(there),
      LocalTime(there.hour, there.minute, zone),
    );
  }

  final CalendarDay day;
  final LocalTime? time;

  /// The same moment as it was in [zone]: the day may change with the time.
  /// Without a time there is no moment, only a day.
  LocalMoment inZone(String zone) {
    final t = time;
    if (t == null || !isTimeZone(t.zone)) return this;
    return LocalMoment.at(
      tz.TZDateTime(
        _location(t.zone),
        day.year,
        day.month,
        day.day,
        t.hour,
        t.minute,
      ),
      zone,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is LocalMoment && other.day == day && other.time == time;

  @override
  int get hashCode => Object.hash(day, time);

  @override
  String toString() => '$day $time';
}

bool _loaded = false;

/// The time zone database, read the first time it is needed.
tz.LocationDatabase get _zones {
  if (!_loaded) {
    data.initializeTimeZones();
    _loaded = true;
  }
  return tz.timeZoneDatabase;
}

tz.Location _location(String zone) => _zones.get(zone);

/// Whether [zone] is a time zone Qirsh knows.
bool isTimeZone(String zone) => _zones.locations.containsKey(zone);

/// The time zones to pick from: one per place, without the old names such as
/// US/Pacific.
final List<String> timeZones = [
  for (final zone in _zones.locations.keys)
    if (_places.any(zone.startsWith)) zone,
]..sort();

const _places = [
  'Africa/',
  'America/',
  'Antarctica/',
  'Arctic/',
  'Asia/',
  'Atlantic/',
  'Australia/',
  'Europe/',
  'Indian/',
  'Pacific/',
];
