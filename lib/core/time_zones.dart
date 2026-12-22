import 'package:timezone/data/latest_all.dart' as data;
import 'package:timezone/timezone.dart' as tz;

import '../domain/calendar_day.dart';
import '../domain/local_time.dart';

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

/// The time zones to pick from, by place. Names by country or rule, such as
/// US/Pacific, are left out; a place's older spelling is not.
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
