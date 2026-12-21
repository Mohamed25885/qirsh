import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/installment.dart';
import 'package:qirsh/domain/money.dart';

Money egp(int minor) => Money(minor, 'EGP');

void main() {
  group('flat and reducing (unchanged, ADR 0038)', () {
    test('18% flat over 12 months: EGP 3,540 each, EGP 6,480 interest, '
        '31.7% a year', () {
      final s = installmentSchedule(
        principal: egp(3600000),
        rateBp: 1800,
        method: FinancingMethod.flat,
        months: 12,
      );
      expect(s.each, egp(354000));
      expect(s.amounts, everyElement(egp(354000)));
      expect(s.amounts, hasLength(12));
      expect(s.interest, egp(648000));
      expect(s.commission, egp(0));
      expect(s.total, egp(4248000));
      expect(s.trueCostPercent, 31.7);
    });

    test('True Cost for a flat-rate plan is higher than the quoted rate', () {
      for (final months in [6, 12, 18, 24]) {
        final s = installmentSchedule(
          principal: egp(3600000),
          rateBp: 1800,
          method: FinancingMethod.flat,
          months: months,
        );
        expect(s.trueCostPercent, greaterThan(18), reason: '$months months');
      }
    });

    test('a 0% plan costs exactly the principal and has a 0% True Cost', () {
      for (final method in FinancingMethod.values) {
        final s = installmentSchedule(
          principal: egp(3600000),
          rateBp: 0,
          method: method,
          months: 12,
        );
        expect(s.each, egp(300000), reason: '$method');
        expect(s.interest, egp(0), reason: '$method');
        expect(s.commission, egp(0), reason: '$method');
        expect(s.total, egp(3600000), reason: '$method');
        expect(s.trueCostPercent, 0, reason: '$method');
      }
    });

    test('reducing balance: 18% over 12 months is about EGP 916.80 a month '
        'and 18% a year', () {
      final s = installmentSchedule(
        principal: egp(1000000),
        rateBp: 1800,
        method: FinancingMethod.reducing,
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
        method: FinancingMethod.flat,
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
        method: FinancingMethod.flat,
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
          method: FinancingMethod.flat,
          months: 12,
        ),
        throwsArgumentError,
      );
      expect(
        () => installmentSchedule(
          principal: egp(100),
          rateBp: 40001,
          method: FinancingMethod.flat,
          months: 12,
        ),
        throwsArgumentError,
      );
      expect(
        () => installmentSchedule(
          principal: egp(100),
          rateBp: -1,
          method: FinancingMethod.flat,
          months: 12,
        ),
        throwsArgumentError,
      );
      expect(
        () => installmentSchedule(
          principal: egp(100),
          rateBp: 0,
          method: FinancingMethod.flat,
          months: 0,
        ),
        throwsArgumentError,
      );
    });
  });

  group('rate basis', () {
    test('an interest method allows Annual or Monthly, a commission method '
        'only One-time (#110)', () {
      expect(rateBasesFor(FinancingMethod.flat), [
        RateBasis.annual,
        RateBasis.monthly,
      ]);
      expect(rateBasesFor(FinancingMethod.reducing), [
        RateBasis.annual,
        RateBasis.monthly,
      ]);
      expect(rateBasesFor(FinancingMethod.upfrontCommission), [
        RateBasis.oneTime,
      ]);
      expect(rateBasesFor(FinancingMethod.financedCommission), [
        RateBasis.oneTime,
      ]);
    });

    test('each method starts on a basis it allows', () {
      for (final m in FinancingMethod.values) {
        expect(rateBasesFor(m), contains(defaultBasisFor(m)), reason: '$m');
      }
    });

    test('a monthly rate is read as twelve times itself', () {
      final monthly = installmentScheduleFor(
        InstallmentTerms(
          principal: egp(1000000),
          method: FinancingMethod.flat,
          rateBp: 150,
          rateBasis: RateBasis.monthly,
          months: 12,
        ),
      );
      final annual = installmentSchedule(
        principal: egp(1000000),
        rateBp: 1800,
        method: FinancingMethod.flat,
        months: 12,
      );
      expect(monthly.amounts, annual.amounts);
      expect(monthly.trueCostPercent, annual.trueCostPercent);
    });

    test('a one-time rate is not an interest rate, so flat and reducing '
        'refuse it', () {
      for (final method in [FinancingMethod.flat, FinancingMethod.reducing]) {
        expect(
          () => installmentScheduleFor(
            InstallmentTerms(
              principal: egp(100000),
              method: method,
              rateBp: 845,
              rateBasis: RateBasis.oneTime,
              months: 12,
            ),
          ),
          throwsArgumentError,
          reason: '$method',
        );
      }
    });
  });

  group('upfront commission (NBE regression)', () {
    test('EGP 895 at 8.45% over 6 months: commission 75.63, installments '
        '149.17 x 5 + 149.15, total 970.63', () {
      final s = installmentSchedule(
        principal: egp(89500),
        rateBp: 845,
        method: FinancingMethod.upfrontCommission,
        months: 6,
      );
      expect(s.commission, egp(7563));
      expect(
        s.amounts,
        [egp(14917), egp(14917), egp(14917), egp(14917), egp(14917), egp(14915)],
      );
      expect(s.total, egp(97063));
      expect(s.interest, egp(0));
    });

    test('EGP 1,000 at 8.45% over 6 months: commission 84.50, installments '
        '166.67 x 5 + 166.65', () {
      final s = installmentSchedule(
        principal: egp(100000),
        rateBp: 845,
        method: FinancingMethod.upfrontCommission,
        months: 6,
      );
      expect(s.commission, egp(8450));
      expect(
        s.amounts,
        [egp(16667), egp(16667), egp(16667), egp(16667), egp(16667), egp(16665)],
      );
      expect(s.total, egp(108450));
    });

    test('the principal installments sum to exactly the principal', () {
      final s = installmentSchedule(
        principal: egp(89500),
        rateBp: 845,
        method: FinancingMethod.upfrontCommission,
        months: 6,
      );
      expect(s.amounts.fold(0, (sum, m) => sum + m.minorUnits), 89500);
    });
  });

  group('financed commission', () {
    test('the commission sits inside the financed balance and the '
        'installments sum to principal plus commission', () {
      final s = installmentSchedule(
        principal: egp(100000),
        rateBp: 845,
        method: FinancingMethod.financedCommission,
        months: 6,
      );
      expect(s.commission, egp(8450));
      expect(s.amounts, everyElement(egp(18075)));
      expect(s.amounts.fold(0, (sum, m) => sum + m.minorUnits), 108450);
      expect(s.total, egp(108450));
      expect(s.interest, egp(0));
    });

    test('a financed commission is not spread the same way as an upfront '
        'one', () {
      final upfront = installmentSchedule(
        principal: egp(89500),
        rateBp: 845,
        method: FinancingMethod.upfrontCommission,
        months: 6,
      );
      final financed = installmentSchedule(
        principal: egp(89500),
        rateBp: 845,
        method: FinancingMethod.financedCommission,
        months: 6,
      );
      expect(upfront.each, egp(14917));
      expect(financed.each, egp(16177));
      expect(financed.total.minorUnits, upfront.total.minorUnits);
    });
  });

  group('rate range (0 to 400%)', () {
    test('a quoted rate is read from 0 to 400 with up to two decimals', () {
      expect(parseRateBp('18'), 1800);
      expect(parseRateBp('0'), 0);
      expect(parseRateBp('100'), 10000);
      expect(parseRateBp('150'), 15000);
      expect(parseRateBp('400'), 40000);
      expect(parseRateBp('8.45'), 845);
      expect(parseRateBp('17.5'), 1750);
      expect(parseRateBp('17.55'), 1755);
      expect(parseRateBp('100.01'), 10001);
      expect(parseRateBp(' 18 '), 1800);
      expect(parseRateBp('١٨'), 1800);
      expect(parseRateBp('18٫5'), 1850);
      expect(parseRateBp('400.01'), isNull);
      expect(parseRateBp('401'), isNull);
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
      expect(formatRateBp(15000), '150');
      expect(formatRateBp(40000), '400');
    });

    test('the cap is 400%', () {
      expect(maxRateBp, 40000);
    });
  });

  group('True Cost (nominal and effective)', () {
    test('18% flat over 12 months is 31.7% nominal and 36.8% effective', () {
      final s = installmentSchedule(
        principal: egp(3600000),
        rateBp: 1800,
        method: FinancingMethod.flat,
        months: 12,
      );
      expect(s.trueCostPercent, 31.7);
      expect(s.trueCostEffectivePercent, closeTo(36.8, 0.1));
    });

    test('a reducing plan\'s nominal True Cost is its quoted rate and the '
        'effective one is a little more', () {
      final s = installmentSchedule(
        principal: egp(1000000),
        rateBp: 1800,
        method: FinancingMethod.reducing,
        months: 12,
      );
      expect(s.trueCostPercent, 18.0);
      expect(s.trueCostEffectivePercent, closeTo(19.6, 0.2));
    });

    test('a 0% plan has no True Cost at all', () {
      final s = installmentSchedule(
        principal: egp(3600000),
        rateBp: 0,
        method: FinancingMethod.flat,
        months: 12,
      );
      expect(s.trueCostPercent, 0);
      expect(s.trueCostEffectivePercent, 0);
    });
  });

  group('the solver (bracketing, no annual cap)', () {
    test('a short plan with a big one-time charge solves a monthly rate '
        'above 100%', () {
      final s = installmentSchedule(
        principal: egp(100),
        rateBp: 40000,
        method: FinancingMethod.financedCommission,
        months: 3,
      );
      expect(s.trueCostPercent, greaterThan(1200));
    });

    test('flows that never cover the purchase have no solution', () {
      expect(solveTrueCost(const [TrueCostFlow(0, -1000), TrueCostFlow(1, 500)]), isNull);
      expect(solveTrueCost(const [TrueCostFlow(0, -100)]), isNull);
    });

    test('flows that exactly cover the purchase are a 0% cost', () {
      final cost = solveTrueCost(const [TrueCostFlow(0, -100), TrueCostFlow(1, 100)]);
      expect(cost, isNotNull);
      expect(cost!.nominalPercent, 0);
      expect(cost.effectivePercent, 0);
    });
  });

  test('reducing at 400% over 360 months stays exact and never overflows', () {
    final s = installmentSchedule(
      principal: egp(100000000),
      rateBp: 40000,
      method: FinancingMethod.reducing,
      months: 360,
    );
    expect(s.amounts, hasLength(360));
    expect(s.amounts.every((m) => m.minorUnits >= 0), isTrue);
    expect(s.amounts.last.minorUnits, greaterThan(0));
    expect(s.total.minorUnits, greaterThan(s.amounts.first.minorUnits));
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
}
