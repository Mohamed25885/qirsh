import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/installment.dart';
import 'package:qirsh/domain/money.dart';

Money egp(int minor) => Money(minor, 'EGP');

void main() {
  test('18% flat over 12 months: EGP 3,540 each, EGP 6,480 interest, '
      '31.7% a year', () {
    final s = installmentSchedule(
      principal: egp(3600000),
      rateBp: 1800,
      rateType: RateType.flat,
      months: 12,
    );
    expect(s.each, egp(354000));
    expect(s.amounts, everyElement(egp(354000)));
    expect(s.amounts, hasLength(12));
    expect(s.interest, egp(648000));
    expect(s.total, egp(4248000));
    expect(s.trueCostPercent, 31.7);
  });

  test('True Cost for a flat-rate plan is higher than the quoted rate', () {
    for (final months in [6, 12, 18, 24]) {
      final s = installmentSchedule(
        principal: egp(3600000),
        rateBp: 1800,
        rateType: RateType.flat,
        months: months,
      );
      expect(s.trueCostPercent, greaterThan(18), reason: '$months months');
    }
  });

  test('a 0% plan costs exactly the principal and has a 0% True Cost', () {
    for (final type in RateType.values) {
      final s = installmentSchedule(
        principal: egp(3600000),
        rateBp: 0,
        rateType: type,
        months: 12,
      );
      expect(s.each, egp(300000));
      expect(s.interest, egp(0));
      expect(s.total, egp(3600000));
      expect(s.trueCostPercent, 0);
    }
  });

  test('reducing balance: 18% over 12 months is about EGP 916.80 a month '
      'and 18% a year', () {
    final s = installmentSchedule(
      principal: egp(1000000),
      rateBp: 1800,
      rateType: RateType.reducing,
      months: 12,
    );
    expect(s.amounts.first, egp(91680));
    expect(s.amounts.last, egp(91681));
    expect(s.total, egp(1100161));
    expect(s.trueCostPercent, 18.0);
  });

  test('the last Installment carries the rounding remainder and the parts '
      'add up exactly', () {
    final s = installmentSchedule(
      principal: egp(1000000),
      rateBp: 1800,
      rateType: RateType.flat,
      months: 12,
    );
    expect(s.amounts.first, egp(98333));
    expect(s.amounts.last, egp(98337));
    expect(s.total, egp(1180000));
    expect(s.amounts.fold(0, (sum, m) => sum + m.minorUnits), 1180000);
  });

  test('a one-month plan is one Installment of principal plus interest', () {
    final s = installmentSchedule(
      principal: egp(1000000),
      rateBp: 1800,
      rateType: RateType.flat,
      months: 1,
    );
    expect(s.amounts, [egp(1015000)]);
    expect(s.trueCostPercent, 18.0);
  });

  test('impossible terms are refused', () {
    expect(
      () => installmentSchedule(
        principal: egp(0),
        rateBp: 0,
        rateType: RateType.flat,
        months: 12,
      ),
      throwsArgumentError,
    );
    expect(
      () => installmentSchedule(
        principal: egp(100),
        rateBp: 10001,
        rateType: RateType.flat,
        months: 12,
      ),
      throwsArgumentError,
    );
    expect(
      () => installmentSchedule(
        principal: egp(100),
        rateBp: -1,
        rateType: RateType.flat,
        months: 12,
      ),
      throwsArgumentError,
    );
    expect(
      () => installmentSchedule(
        principal: egp(100),
        rateBp: 0,
        rateType: RateType.flat,
        months: 0,
      ),
      throwsArgumentError,
    );
  });

  test('due dates are monthly from the first due date and clamp short '
      'months', () {
    final first = CalendarDay(2026, 10, 25);
    expect(installmentDueDate(first, 0), CalendarDay(2026, 10, 25));
    expect(installmentDueDate(first, 1), CalendarDay(2026, 11, 25));
    expect(installmentDueDate(first, 2), CalendarDay(2026, 12, 25));
    expect(installmentDueDate(first, 3), CalendarDay(2027, 1, 25));
    // 31 January falls on 28 February, then back on 31 March.
    final end = CalendarDay(2027, 1, 31);
    expect(installmentDueDate(end, 1), CalendarDay(2027, 2, 28));
    expect(installmentDueDate(end, 2), CalendarDay(2027, 3, 31));
    expect(installmentDueDate(CalendarDay(2027, 12, 15), 1), CalendarDay(2028, 1, 15));
  });

  test('a quoted rate is read from 0 to 100 with up to two decimals', () {
    expect(parseRateBp('18'), 1800);
    expect(parseRateBp('0'), 0);
    expect(parseRateBp('100'), 10000);
    expect(parseRateBp('17.5'), 1750);
    expect(parseRateBp('17.55'), 1755);
    expect(parseRateBp(' 18 '), 1800);
    expect(parseRateBp('١٨'), 1800);
    expect(parseRateBp('18٫5'), 1850);
    expect(parseRateBp('100.01'), isNull);
    expect(parseRateBp('180'), isNull);
    expect(parseRateBp('-1'), isNull);
    expect(parseRateBp('abc'), isNull);
    expect(parseRateBp(''), isNull);
    expect(parseRateBp('18.555'), isNull);
  });

  test('a quoted rate is written without needless decimals', () {
    expect(formatRateBp(1800), '18');
    expect(formatRateBp(1750), '17.5');
    expect(formatRateBp(1755), '17.55');
    expect(formatRateBp(0), '0');
    expect(formatRateBp(10000), '100');
  });
}
