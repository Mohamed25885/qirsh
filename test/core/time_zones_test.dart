import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/core/time_zones.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/local_time.dart';

void main() {
  const cairo = 'Africa/Cairo', hanoi = 'Asia/Ho_Chi_Minh';

  test('one moment is two calendar days in two time zones', () {
    // 21:30 UTC: 23:30 in Cairo, half past four the next morning in Hanoi.
    final instant = DateTime.utc(2026, 12, 13, 21, 30);
    expect(
      LocalMoment.at(instant, cairo),
      LocalMoment(CalendarDay(2026, 12, 13), LocalTime(23, 30, cairo)),
    );
    expect(
      LocalMoment.at(instant, hanoi),
      LocalMoment(CalendarDay(2026, 12, 14), LocalTime(4, 30, hanoi)),
    );
  });

  test('another time zone keeps the moment, and there and back is the same', () {
    final here = LocalMoment(
      CalendarDay(2026, 12, 13),
      LocalTime(23, 30, cairo),
    );
    final there = here.inZone(hanoi);
    expect(there.day, CalendarDay(2026, 12, 14));
    expect(there.time!.clock, '04:30');
    expect(there.inZone(cairo), here);
    // Summer time in Cairo: one hour closer to Hanoi.
    expect(
      LocalMoment(
        CalendarDay(2026, 7, 1),
        LocalTime(12, 0, cairo),
      ).inZone(hanoi).time!.clock,
      '16:00',
    );
  });

  test('without a time there is only a day', () {
    final day = LocalMoment(CalendarDay(2026, 12, 13));
    expect(day.inZone(hanoi), day);
  });

  test('a stored time reads back, and anything else is no time', () {
    expect(LocalTime.tryParse('02:05', hanoi), LocalTime(2, 5, hanoi));
    expect(LocalTime(2, 5, hanoi).clock, '02:05');
    for (final bad in [null, '', '2:05', '24:00', '12:60', '12:30:00']) {
      expect(LocalTime.tryParse(bad, hanoi), isNull, reason: '$bad');
    }
    expect(LocalTime.tryParse('02:05', null), isNull);
    expect(() => LocalTime(24, 0, hanoi), throwsArgumentError);
  });

  test('zones are offered by place, and an older spelling is still known', () {
    expect(isTimeZone('Asia/Calcutta'), isTrue);
    expect(isTimeZone('GMT+02:00'), isFalse);
    expect(timeZones, containsAll([cairo, hanoi]));
    expect(timeZones, isNot(contains('US/Pacific')));
  });
}
