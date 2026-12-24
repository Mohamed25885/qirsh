import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/language_model.dart';
import 'package:qirsh/domain/message_reader.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/receipt_reading.dart';
import 'package:qirsh/domain/receipt_rules.dart';

/// Every receipt and message here is invented.
void main() {
  test('the JSON is found among other words, and broken JSON is nothing', () {
    expect(jsonIn('Sure!\n```json\n{"a":1}\n``` Done.'), {'a': 1});
    expect(jsonIn('no idea'), isNull);
    expect(jsonIn('{"a":'), isNull);
    expect(jsonIn('} {'), isNull);
    expect(jsonIn(''), isNull);
  });

  group('receipt', () {
    const text =
        'BLUE CUP\n11/12/2026\nLatte 70.00\nSubtotal 70.00\nTotal EGP 79.80';
    ReceiptDraft? said(String json, {String receipt = text}) => receiptAnswer(
      json,
      receipt,
      currency: 'EGP',
      today: CalendarDay(2026, 12, 23),
    );

    test('what is printed counts', () {
      final d = said(
        '{"total":"79.80","date":"11/12/2026","currency":"EGP","shop":"Blue Cup"}',
      )!;
      expect(d.amount, Money(7980, 'EGP'));
      expect(d.day, CalendarDay(2026, 12, 11));
      expect(d.title, 'Blue Cup');
    });

    test('what is made up does not', () {
      expect(
        said('{"total":"97.80","date":"12/12/2026","shop":"Red Cup"}'),
        isNull,
      );
    });

    test('a currency that is not on the receipt stays the rules\' one', () {
      expect(said('{"total":79.80,"currency":"USD"}')!.amount!.currency, 'EGP');
    });

    test('empty, broken and odd answers say nothing', () {
      for (final a in [
        '',
        '{"total":"","date":"","currency":"","shop":""}',
        '{"total":["79.80"]}',
        '{"total":"70.00 or 79.80"}',
        '[1]',
      ]) {
        expect(said(a), isNull, reason: a);
      }
    });

    test('Arabic digits', () {
      expect(
        said('{"total":"٧٩٫٨٠"}', receipt: 'الاجمالي ٧٩٫٨٠')!.amount,
        Money(7980, 'EGP'),
      );
    });

    test('beside the rules, only what differs is kept', () {
      final rules = ReceiptDraft(title: 'BLUE CUP', amount: Money(7980, 'EGP'));
      expect(
        rules
            .beside(ReceiptDraft(title: 'Blue Cup', amount: Money(7980, 'EGP')))
            .other,
        isNull,
      );
      final other = rules
          .beside(
            ReceiptDraft(
              amount: Money(7000, 'EGP'),
              day: CalendarDay(2026, 12, 11),
            ),
          )
          .other!;
      expect(other.amount, Money(7000, 'EGP'));
      expect(other.day, CalendarDay(2026, 12, 11));
      expect(other.title, isNull);
    });
  });

  group('bank message', () {
    const text = 'Nile Bank: EGP 640.00 at Green Market, balance EGP 9,100.50';

    test('kind, amount and shop', () {
      expect(
        messageAnswer(
          '{"kind":"expense","amount":"640","currency":"EGP","shop":"Green Market"}',
          text,
        ),
        (
          kind: MessageKind.expense,
          amount: Money(64000, 'EGP'),
          title: 'Green Market',
        ),
      );
    });

    test('a balance, a made-up amount and an unknown kind are left out', () {
      expect(messageAnswer('{"kind":"gift","amount":"9100.50"}', text), isNull);
      expect(
        messageAnswer('{"kind":"income","amount":"64.00","shop":"Souk"}', text),
        (kind: MessageKind.income, amount: null, title: null),
      );
    });

    test('the currency next to the number, and the one it names', () {
      Money? amount(String json, [String message = text]) =>
          messageAnswer(json, message)?.amount;
      expect(amount('{"amount":"EGP 640.00"}'), Money(64000, 'EGP'));
      const both = 'Nile Bank: USD 20.00 or EGP 20.00 at Shop';
      expect(
        amount('{"amount":"20.00","currency":"EGP"}', both),
        Money(2000, 'EGP'),
      );
      expect(
        amount('{"amount":"20.00","currency":"USD"}', both),
        Money(2000, 'USD'),
      );
    });

    test('nothing to say', () {
      expect(messageAnswer('I cannot help', text), isNull);
      expect(messageAnswer('{"kind":"","amount":""}', text), isNull);
    });
  });
}
