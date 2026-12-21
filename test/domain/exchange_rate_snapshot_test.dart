import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/exchange_rate_snapshot.dart';
import 'package:qirsh/domain/installment.dart';
import 'package:qirsh/domain/installment_plan.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/rate.dart';

Money money(int minor, String currency) => Money(minor, currency);

ExchangeRateSnapshot snapshot(
  String rate, {
  RateKind kind = RateKind.manual,
  CalendarDay? effective,
  CalendarDay? recorded,
}) => ExchangeRateSnapshot(
  rate: Rate.tryParse(rate)!,
  kind: kind,
  effectiveDate: effective ?? CalendarDay(2026, 2, 5),
  recordedDate: recorded ?? CalendarDay(2026, 2, 5),
);

void main() {
  group('an exchange-rate snapshot', () {
    test('converts a purchase into the repayment currency exactly', () {
      // USD 100 at 50.25 EGP/USD is EGP 5,025.00.
      final s = snapshot('50.25');
      expect(s.convert(money(10000, 'USD'), 'EGP'), money(502500, 'EGP'));
    });

    test('converts the other way, EGP into USD', () {
      // EGP 1,000 at 0.0199 USD/EGP is USD 19.90.
      final s = snapshot('0.0199');
      expect(s.convert(money(100000, 'EGP'), 'USD'), money(1990, 'USD'));
    });

    test('converts a 0-decimal currency into a 2-decimal one', () {
      // JPY 1,000 at 0.31 EGP/JPY is EGP 310.00.
      final s = snapshot('0.31');
      expect(s.convert(money(1000, 'JPY'), 'EGP'), money(31000, 'EGP'));
    });

    test('converts a 3-decimal currency into a 2-decimal one, rounding once',
        () {
      // KWD 1.500 at 4.75 EGP/KWD is EGP 7.125, rounded half away to 7.13.
      final s = snapshot('4.75');
      expect(s.convert(money(1500, 'KWD'), 'EGP'), money(713, 'EGP'));
    });

    test('keeps its rate, kind and dates', () {
      final s = snapshot(
        '50.25',
        kind: RateKind.fetched,
        effective: CalendarDay(2026, 2, 5),
        recorded: CalendarDay(2026, 2, 6),
      );
      expect(s.rate, Rate.tryParse('50.25'));
      expect(s.kind, RateKind.fetched);
      expect(s.effectiveDate, CalendarDay(2026, 2, 5));
      expect(s.recordedDate, CalendarDay(2026, 2, 6));
    });

    test('is a value: two snapshots of the same rate and dates are equal', () {
      expect(snapshot('50.25'), snapshot('50.25'));
      expect(
        snapshot('50.25', effective: CalendarDay(2026, 2, 5)),
        isNot(snapshot('50.25', effective: CalendarDay(2026, 2, 6))),
      );
    });
  });

  group('a plan and its currency', () {
    InstallmentPlan plan({
      Money? principal,
      Money? purchase,
      CalendarDay? purchaseDate,
      ExchangeRateSnapshot? rate,
    }) => InstallmentPlan(
      id: 'p',
      name: 'Laptop',
      principal: principal ?? money(502500, 'EGP'),
      rateBp: 0,
      method: FinancingMethod.flat,
      months: 6,
      firstDue: CalendarDay(2026, 3, 1),
      accountId: 'visa',
      purchase: purchase,
      purchaseDate: purchaseDate,
      exchangeRate: rate,
    );

    test('a same-currency plan is not cross-currency and repays in its own '
        'currency', () {
      final p = plan(principal: money(100000, 'EGP'));
      expect(p.isCrossCurrency, isFalse);
      expect(p.purchaseCurrency, 'EGP');
      expect(p.currency, 'EGP');
      expect(p.purchase, isNull);
    });

    test('a cross-currency plan keeps the purchase and repays in the '
        'repayment currency', () {
      final p = plan(
        principal: money(502500, 'EGP'),
        purchase: money(10000, 'USD'),
        purchaseDate: CalendarDay(2026, 2, 5),
        rate: snapshot('50.25'),
      );
      expect(p.isCrossCurrency, isTrue);
      expect(p.purchaseCurrency, 'USD');
      expect(p.currency, 'EGP');
      // The schedule is always in the repayment currency.
      expect(p.schedule.total.currency, 'EGP');
    });
  });
}
