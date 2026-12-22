import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/goal.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/rate.dart';

Money egp(num amount) => Money((amount * 100).round(), 'EGP');
CalendarDay day(String text) => CalendarDay.parse(text);

GoalCheck check({
  num target = 20000,
  String date = '2027-03-22',
  num start = 12000,
  num arrived = 2000,
  num? saved,
  String today = '2026-12-22',
}) => GoalCheck(
  target: egp(target),
  date: day(date),
  start: egp(start),
  arrived: egp(arrived),
  saved: egp(saved ?? start + arrived),
  today: day(today),
);

void main() {
  group('months left', () {
    for (final (today, date, months) in [
      ('2026-12-22', '2027-03-22', 4),
      ('2026-12-01', '2027-06-30', 7),
      ('2026-12-31', '2027-01-01', 2),
      ('2026-12-22', '2026-12-30', 1),
      ('2026-12-22', '2026-12-22', 1),
      // Over, even within the same month.
      ('2026-12-22', '2026-12-21', 0),
      ('2026-12-22', '2025-12-30', 0),
    ]) {
      test('$today to $date is $months', () {
        expect(monthsLeft(day(today), day(date)), months);
      });
    }
  });

  group('needed monthly amount', () {
    for (final (name, target, start, months, needed) in [
      ('divides evenly', 20000, 12000, 4, 2000),
      ('rounds up to a whole unit', 10000, 0, 3, 3334),
      ('rounds up a small remainder', 24000, 0, 7, 3429),
      ('the last month needs all that is left', 2400, 1800, 1, 600),
      ('never more than what is left', 2400.5, 1800, 1, 600.5),
      ('nothing when it is all there', 2400, 2400, 3, 0),
      ('nothing when there is more', 2400, 3000, 3, 0),
    ]) {
      test(name, () {
        expect(neededMonthly(egp(target), egp(start), months), egp(needed));
      });
    }

    test('in a currency without decimals', () {
      expect(
        neededMonthly(Money(1000, 'VND'), Money(0, 'VND'), 3),
        Money(334, 'VND'),
      );
    });
  });

  group('check', () {
    test('on track once this month has brought the needed amount', () {
      final c = check();
      expect(c.status, GoalStatus.onTrack);
      expect(c.needed, egp(2000));
      expect(c.short, egp(0));
      expect(c.leftAtStart, egp(8000));
      expect(c.months, 4);
    });

    test('the needed amount does not shrink as money arrives', () {
      expect(check(arrived: 500).needed, egp(2000));
      expect(check(arrived: 1999).needed, egp(2000));
    });

    test('behind by what is still missing this month', () {
      final c = check(arrived: 500);
      expect(c.status, GoalStatus.behind);
      expect(c.short, egp(1500));
    });

    test('money taken out can make it behind', () {
      expect(check(arrived: 2000 - 3000).short, egp(3000));
    });

    test('in the last month everything left is needed', () {
      final c = check(
        target: 2400,
        date: '2026-12-30',
        start: 1800,
        arrived: 0,
      );
      expect(c.status, GoalStatus.behind);
      expect(c.short, egp(600));
      expect(c.isLate, isFalse);
    });

    test('after its date it is behind with what is left', () {
      final c = check(
        target: 5000,
        date: '2026-12-15',
        start: 3000,
        arrived: 1200,
      );
      expect(c.isLate, isTrue);
      expect(c.status, GoalStatus.behind);
      expect(c.left, egp(800));
      expect(c.short, egp(800));
    });

    test('reached with all of it, also after its date', () {
      expect(check(start: 18000).status, GoalStatus.reached);
      expect(
        check(date: '2026-12-01', start: 20000, arrived: 0).status,
        GoalStatus.reached,
      );
    });

    test('nothing needed, but money left it: behind until it is back', () {
      final c = check(start: 20000, arrived: -500);
      expect(c.status, GoalStatus.behind);
      expect(c.short, egp(500));
    });

    test('in the last month a rate that moved never makes up the rest', () {
      GoalCheck last(int saved) => GoalCheck(
        target: Money(100000, 'USD'),
        date: day('2026-12-31'),
        start: Money(90000, 'USD'),
        arrived: Money(10000, 'USD'),
        saved: Money(saved, 'USD'),
        today: day('2026-12-22'),
      );
      // The needed 100 came in, but the rest is worth less than on the 1st.
      expect(last(91800).status, GoalStatus.behind);
      expect(last(91800).short, Money(8200, 'USD'));
      expect(last(91800).needed, Money(18200, 'USD'));
      expect(last(91800).leftAtStart, Money(18200, 'USD'));
      expect(last(100000).status, GoalStatus.reached);
      // The fixes count the same amount: 182 at 60 a month is 4 months.
      expect(last(91800).fixes(Money(6000, 'USD'))!.months, 4);
      expect(last(91800).fixes(Money(15000, 'USD'))!.months, 2);
    });

    test('never short of more than all that is left', () {
      final c = check(start: 20300, arrived: -500);
      expect(c.left, egp(200));
      expect(c.short, egp(200));
      expect(c.status, GoalStatus.behind);
    });

    test('works with amounts converted into the target currency', () {
      final c = GoalCheck(
        target: Money(150000, 'USD'),
        date: day('2027-08-31'),
        start: Money(35000, 'USD'),
        arrived: Money(15000, 'USD'),
        saved: Money(50000, 'USD'),
        today: day('2026-12-22'),
      );
      expect(c.needed, Money(12800, 'USD'));
      expect(c.status, GoalStatus.onTrack);
    });
  });

  group('progress', () {
    final today = day('2026-12-22');
    GoalProgress japan({
      int balance = 2465000,
      int start = 1725500,
      String? rate = '0.02028397',
    }) => GoalProgress(
      goal: Goal(
        id: 'g',
        name: 'Japan',
        accountId: 'a',
        target: Money(150000, 'USD'),
        date: day('2027-08-31'),
      ),
      balance: Money(balance, 'EGP'),
      start: Money(start, 'EGP'),
      arrived: Money(balance - start, 'EGP'),
      today: today,
      startRate: rate == null ? null : Rate.tryParse(rate),
      rate: rate == null ? null : Rate.tryParse(rate),
    );

    test('a target in another currency is checked in whole units', () {
      final p = japan();
      expect(p.converted, isTrue);
      expect(p.check!.saved, Money(50000, 'USD'));
      expect(p.check!.needed, Money(12800, 'USD'));
      expect(p.check!.status, GoalStatus.onTrack);
    });

    test('nothing is said without a rate, unless there is nothing yet', () {
      expect(japan(rate: null).check, isNull);
      expect(
        japan(rate: null, balance: 0, start: 0).check!.needed,
        Money(16700, 'USD'),
      );
    });

    test('putting in what is short, in its own currency, is enough', () {
      final p = japan(balance: 1725500);
      final short = p.shortKept!;
      expect(short.currency, 'EGP');
      expect(short.minorUnits % 100, 0);
      expect(p.after(short, today).check!.status, GoalStatus.onTrack);
    });

    test('a move counts in the month it is dated', () {
      final p = GoalProgress(
        goal: Goal(
          id: 'g',
          name: 'Vietnam',
          accountId: 'a',
          target: egp(20000),
          date: day('2027-03-22'),
        ),
        balance: egp(12500),
        start: egp(12000),
        arrived: egp(500),
        today: today,
      );
      expect(p.converted, isFalse);
      expect(p.shortKept, egp(1500));
      final now = p.after(egp(1500), today);
      expect(now.check!.status, GoalStatus.onTrack);
      expect(now.shortKept, isNull);
      final before = p.after(egp(1500), day('2026-11-30'));
      expect(before.start, egp(13500));
      expect(before.arrived, egp(500));
      expect(before.balance, egp(14000));
      expect(p.after(egp(1500), day('2027-01-01')).arrived, egp(500));
    });
  });

  group('the two fixes', () {
    test('nothing to fix when the affordable amount is enough', () {
      expect(check().fixes(egp(2000)), isNull);
      expect(check().fixes(null), isNull);
      // Reached early this month.
      expect(check(arrived: 8000).fixes(egp(1500)), isNull);
    });

    test('move the date to the month the plan really finishes in', () {
      final fixes = check().fixes(egp(1500))!;
      expect(fixes.date, day('2027-05-22'));
      expect(fixes.months, 6);
      expect(fixes.monthly, egp(2000));
    });

    test('money taken out this month has to come back too', () {
      // 9,000 saved: 11,000 at 1,500 a month is 8 months.
      final fixes = check(arrived: -3000).fixes(egp(1500))!;
      expect(fixes.months, 8);
      expect(fixes.date, day('2027-07-22'));
    });

    test('nothing to fix when it is only short of the rounding', () {
      final c = check(target: 10000, date: '2027-02-22', start: 0, arrived: 0);
      expect(c.needed, egp(3334));
      expect(c.fixes(Money(333350, 'EGP')), isNull);
    });

    test('the same day of a shorter month is its last day', () {
      final fixes = check(
        target: 600,
        date: '2026-12-31',
        start: 0,
        arrived: 0,
      ).fixes(egp(200))!;
      expect(fixes.date, day('2027-02-28'));
      expect(fixes.months, 3);
    });

    test('no date when it would take past 2100', () {
      final fixes = check().fixes(egp(1))!;
      expect(fixes.date, isNull);
      expect(fixes.monthly, egp(2000));
    });

    test('none after its date: it needs a new one first', () {
      expect(check(date: '2026-12-15').fixes(egp(1)), isNull);
    });
  });
}
