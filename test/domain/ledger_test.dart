import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/domain/entry.dart';
import 'package:qirsh/domain/ledger.dart';
import 'package:qirsh/domain/money.dart';

Money egp(int minor) => Money(minor, 'EGP');

void main() {
  group('legs', () {
    test('an Expense has one negative Leg on the paying Account', () {
      expect(expenseLegs(from: 'cash', amount: egp(500)), [
        LegDraft('cash', egp(-500)),
      ]);
    });

    test('Income and a Refund each have one positive Leg', () {
      expect(incomeLegs(into: 'bank', amount: egp(2500000)), [
        LegDraft('bank', egp(2500000)),
      ]);
      expect(refundLegs(into: 'bank', amount: egp(500)), [
        LegDraft('bank', egp(500)),
      ]);
    });

    test('a Transfer between Accounts has two Legs that cancel out', () {
      final legs = transferLegs(from: 'cash', to: 'bank', amount: egp(700));
      expect(legs, [LegDraft('cash', egp(-700)), LegDraft('bank', egp(700))]);
      expect(legs.fold<int>(0, (s, l) => s + l.amount.minorUnits), 0);
    });

    test('a Transfer from External has one positive Leg, to External one '
        'negative', () {
      expect(transferLegs(from: null, to: 'bank', amount: egp(100)), [
        LegDraft('bank', egp(100)),
      ]);
      expect(transferLegs(from: 'bank', to: null, amount: egp(100)), [
        LegDraft('bank', egp(-100)),
      ]);
    });

    test('a Card Payment raises the card and lowers the paying Account', () {
      expect(transferLegs(from: 'bank', to: 'visa', amount: egp(300)), [
        LegDraft('bank', egp(-300)),
        LegDraft('visa', egp(300)),
      ]);
    });

    test('a Card Payment from External has one Leg, on the card', () {
      expect(transferLegs(from: null, to: 'visa', amount: egp(300)), [
        LegDraft('visa', egp(300)),
      ]);
    });

    test('amounts must be above zero', () {
      expect(() => expenseLegs(from: 'a', amount: egp(0)), throwsArgumentError);
      expect(() => incomeLegs(into: 'a', amount: egp(-1)), throwsArgumentError);
      expect(
        () => transferLegs(from: 'a', to: 'b', amount: egp(0)),
        throwsArgumentError,
      );
    });

    test('a Transfer needs two different places, not External both ways', () {
      expect(
        () => transferLegs(from: 'a', to: 'a', amount: egp(1)),
        throwsArgumentError,
      );
      expect(
        () => transferLegs(from: null, to: null, amount: egp(1)),
        throwsArgumentError,
      );
    });
  });

  group('CashFlow', () {
    CashFlow flow(List<FlowEntry> entries) => CashFlow.of(entries, 'EGP');
    FlowEntry e(EntryType t, int net, [String c = 'EGP']) =>
        (type: t, net: Money(net, c));

    test('is zero with no Entries', () {
      final f = flow([]);
      expect(f.moneyIn, egp(0));
      expect(f.moneyOut, egp(0));
      expect(f.externalIn, egp(0));
    });

    test('Income is money in, Expenses are money out', () {
      final f = flow([
        e(EntryType.income, 100000),
        e(EntryType.expense, -2500),
        e(EntryType.expense, -500),
      ]);
      expect(f.moneyIn, egp(100000));
      expect(f.moneyOut, egp(3000));
    });

    test('a Refund reduces money out and is never money in', () {
      final f = flow([e(EntryType.expense, -3000), e(EntryType.refund, 1000)]);
      expect(f.moneyOut, egp(2000));
      expect(f.moneyIn, egp(0));
    });

    test('a Transfer between Accounts counts as nothing', () {
      final f = flow([e(EntryType.transfer, 0), e(EntryType.cardPayment, 0)]);
      expect(f.moneyIn, egp(0));
      expect(f.moneyOut, egp(0));
      expect(f.externalIn, egp(0));
    });

    test('money arriving from External is its own line, not Income', () {
      final f = flow([
        e(EntryType.transfer, 5000),
        e(EntryType.cardPayment, 3000),
      ]);
      expect(f.externalIn, egp(8000));
      expect(f.moneyIn, egp(0));
      expect(f.moneyOut, egp(0));
    });

    test('money sent to External is neither spending nor Income', () {
      final f = flow([e(EntryType.transfer, -5000)]);
      expect(f.moneyIn, egp(0));
      expect(f.moneyOut, egp(0));
      expect(f.externalIn, egp(0));
    });

    test('Entries in another currency are left out', () {
      final f = flow([e(EntryType.income, 900, 'USD')]);
      expect(f.moneyIn, egp(0));
    });
  });

  group('Exchange', () {
    test('has one Leg out in the sent currency and one in in the received', () {
      final legs = exchangeLegs(
        from: 'bank',
        to: 'cash',
        sent: Money(10000, 'USD'),
        received: Money(309300, 'EGP'),
      );
      expect(legs, [
        LegDraft('bank', Money(-10000, 'USD')),
        LegDraft('cash', Money(309300, 'EGP')),
      ]);
    });

    test('needs two Accounts, two currencies and positive amounts', () {
      final usd = Money(100, 'USD'), egp100 = Money(100, 'EGP');
      expect(
        () => exchangeLegs(from: 'a', to: 'a', sent: usd, received: egp100),
        throwsArgumentError,
      );
      expect(
        () => exchangeLegs(from: 'a', to: 'b', sent: usd, received: usd),
        throwsArgumentError,
      );
      expect(
        () => exchangeLegs(
          from: 'a',
          to: 'b',
          sent: usd,
          received: Money(0, 'EGP'),
        ),
        throwsArgumentError,
      );
    });

    test('is never money in, money out or an External inflow', () {
      final flow = CashFlow.of([
        (type: EntryType.exchange, net: egp(309300)),
        (type: EntryType.exchange, net: egp(-309300)),
      ], 'EGP');
      expect(flow.moneyIn, egp(0));
      expect(flow.moneyOut, egp(0));
      expect(flow.externalIn, egp(0));
      expect(flow.uncounted, 0);
    });

    test('counts foreign entries it could not convert, not Exchanges', () {
      final flow = CashFlow.of([
        (type: EntryType.expense, net: Money(-1000, 'USD')),
        (type: EntryType.expense, net: Money(0, 'USD')),
        (type: EntryType.exchange, net: Money(-1000, 'USD')),
        (type: EntryType.expense, net: egp(-500)),
      ], 'EGP');
      expect(flow.moneyOut, egp(500));
      expect(flow.uncounted, 1);
      expect(flow.approximate, isFalse);
    });
  });
}
