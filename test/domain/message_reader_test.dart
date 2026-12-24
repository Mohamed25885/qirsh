import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/message_reader.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/quick_entry_parser.dart';

// Every message here is made up.
final today = CalendarDay(2026, 12, 23);
final known = QuickEntryContext(
  defaultCurrency: 'EGP',
  today: today,
  categoryIds: const {
    'other': 'other',
    'food': 'food',
    'transport': 'transport',
  },
  learned: const {'zahra': 'food'},
  accounts: const [
    ParserAccount(
      id: 'bank',
      currency: 'EGP',
      names: ['Nile'],
      last4s: ['1111'],
    ),
    ParserAccount(
      id: 'card',
      currency: 'EGP',
      names: ['Visa'],
      last4s: ['2222'],
    ),
  ],
);

String say(MessageReading r) => switch (r) {
  NotMoney() => 'drop',
  MessageDraft(:final kind, :final amount, :final accountId) =>
    '${kind.name} ${amount.currency} ${amount.minorUnits} $accountId',
  UnclearMessage(:final reason, :final kind, :final amount, :final accountId) =>
    '? ${reason.name} ${kind?.name} '
        '${amount == null ? null : '${amount.currency} ${amount.minorUnits}'} '
        '$accountId',
};

void main() {
  const reader = RuleMessageReader();
  MessageReading read(String text, {String? sender}) =>
      reader.read(text, known, sender: sender);

  const cases = {
    // Spending.
    'Your card ending 2222 was charged EGP 250.75 at Zahra Market on 22/12/2026. Available balance EGP 9,100.00':
        'expense EGP 25075 card',
    'Purchase of USD 20.00 at Example Store using card **2222. Never share your OTP.':
        'expense USD 2000 card',
    'تم خصم 1,250.50 جنيه من بطاقتك المنتهية بـ 2222 عند متجر الزهرة. الرصيد المتاح 5,000.00 جنيه':
        'expense EGP 125050 card',
    'تمت عملية شراء بمبلغ ٣٠٠ جم ببطاقة رقم ****2222. إذا لم تتم العملية بواسطتك اتصل بنا':
        'expense EGP 30000 card',
    'EGP 90 was debited from account 100200301111 at Corner Shop. If you did not make this call us':
        'expense EGP 9000 bank',
    // Cash out of a machine.
    'ATM withdrawal of EGP 2,000 from card ending with 1111':
        'withdrawal EGP 200000 bank',
    'تم سحب 500 جنيه من ماكينة الصراف بالبطاقة 1111':
        'withdrawal EGP 50000 bank',
    // Money in.
    'Your salary of EGP 15,000.00 has been credited to account 1111':
        'income EGP 1500000 bank',
    'تم إضافة راتب بمبلغ 15000 جنيه إلى حسابك 1111': 'income EGP 1500000 bank',
    'Refund of EGP 80.00 from Example Store to card 2222 was successful':
        'refund EGP 8000 card',
    'تم استرداد مبلغ 80 جنيه على بطاقتك 2222': 'refund EGP 8000 card',
    'You received a transfer of EGP 400 to your account 1111':
        'transferIn EGP 40000 bank',
    'تم تحويل مبلغ 400 جنيه من حسابك 1111 إلى أحمد':
        'transferOut EGP 40000 bank',
    'EGP 400 was transferred from your account 1111 to Test Person':
        'transferOut EGP 40000 bank',
    // Codes, adverts, reminders, friends.
    'Your OTP is 482913 for a purchase of EGP 500 at Example Store': 'drop',
    '482913 is your verification code. Do not share it.': 'drop',
    'رمز التحقق 482913 لعملية شراء بمبلغ 500 جنيه': 'drop',
    'Get 20% off with your card! Spend EGP 500 at any store until Friday':
        'drop',
    'عرض خاص: خصم 20% على مشترياتك فوق 500 جنيه': 'drop',
    'Your statement is ready. Minimum payment EGP 300 due date 5/1/2027':
        'drop',
    'See you at 7, bring 200 EGP with you': 'drop',
    'هات معاك 200 جنيه': 'drop',
    'Lunch tomorrow?': 'drop',
    // A plain declined payment moves nothing.
    'Your purchase of EGP 700 at Example Store on card 2222 was declined due to insufficient funds':
        'drop',
    'تم رفض عملية شراء بمبلغ 700 جنيه ببطاقة 2222': 'drop',
    'Payment of EGP 700 failed. Your card 2222 was not charged.': 'drop',
    // To look at.
    'Payment of EGP 700 failed but the amount was debited from card 2222':
        '? rejectedButTaken null EGP 70000 card',
    'Your purchase of EGP 250 at Zahra Market on card 2222 was reversed':
        '? reversal null EGP 25000 card',
    'تم إلغاء عملية الشراء بمبلغ 250 جنيه على بطاقة 2222':
        '? reversal null EGP 25000 card',
    'Your card ending 9999 was charged EGP 60 at Corner Shop':
        '? account expense EGP 6000 null',
    'EGP 500 was credited to your account 1111': '? kind null EGP 50000 bank',
    'Your card 2222 was charged EGP 60 and then EGP 70':
        '? amount expense null card',
    'A transaction was made on your card ending 2222':
        '? amount null null card',
    'EGP 300 will be debited from your account 1111 on 1/1/2027':
        '? kind null EGP 30000 bank',
    'Did you make a purchase of EGP 900 at Shop with card 2222? Reply YES or NO':
        '? kind null EGP 90000 card',
    'Purchase of EGP 90 at Shop on card 2222 is pending approval':
        '? kind null EGP 9000 card',
    'Your card 2222 was charged EGP 60, refund of EGP 60 is on its way':
        '? amount null null card',
    'You earned EGP 25 cashback on your purchase with card 2222':
        '? kind null EGP 2500 card',
    'تم خصم مصاريف سنوية 300 جنيه من حسابك 1111': '? kind null EGP 30000 bank',
    'رمز المرور لمرة واحدة 5521 لإتمام شراء بمبلغ 90 جم بطاقة 2222': 'drop',
    'لم تتم عملية الشراء بمبلغ 90 جنيه بطاقة 2222 لعدم كفاية الرصيد': 'drop',
    'We received your credit card payment of EGP 3,000 on card 2222':
        '? account cardPayment EGP 300000 card',
    'تم سداد مديونية بطاقة 2222 بمبلغ 3000 جنيه':
        '? account cardPayment EGP 300000 card',
    'Your credit limit was changed to EGP 40,000 for card 2222': 'drop',
    'Dear customer, transaction EGP 340.00 on card xxxx2222 at MADE UP CAFE, CAIRO on 23/12/26 14:05. Avl limit EGP 12,000':
        'expense EGP 34000 card',
    // Kept: real payments with a code, a "not you?" line or few words.
    'Your purchase of EGP 700 at Noon with card 2222 was successful, approval code 123456':
        'expense EGP 70000 card',
    'Your authorization code is 482913 for a purchase of EGP 500 with card 2222': 'drop',
    'تمت عملية شراء بمبلغ 90 جنيه ببطاقة 2222 عند نون. في حالة لم تتم العملية بواسطتك اتصل بنا':
        'expense EGP 9000 card',
    'تمت عملية شراء بمبلغ 90 جنيه ببطاقة 2222 عند نون. إن لم تتم العملية بواسطتك اتصل بنا':
        'expense EGP 9000 card',
    'Purchase of EGP 90 at Noon on card 2222. Not approved by you? Call 19000':
        'expense EGP 9000 card',
    'EGP 90 payment on card 2222 failed. The deducted amount will be returned within 14 days':
        '? rejectedButTaken null EGP 9000 card',
    'لم تتم العملية وخصم المبلغ 90 جنيه من بطاقة 2222':
        '? rejectedButTaken null EGP 9000 card',
    'لم تتم العملية بمبلغ 90 جنيه بطاقة 2222 ولم يتم خصم المبلغ': 'drop',
    'تم خصم 50 درهم من بطاقة 2222 عند نون': 'expense AED 5000 card',
    'تم خصم 50 ريال من بطاقة 2222 عند نون': '? amount expense null card',
    'You paid £50 at Noon with card 2222': 'expense GBP 5000 card',
    'Purchase EGP 90 at Noon card 2222 approval code 123456': 'expense EGP 9000 card',
    'Card 2222 was charged EGP 90 at Noon. Ref code: 123456': 'expense EGP 9000 card',
    'تم خصم 90 جنيه من بطاقة 2222 عند نون. كود الموافقة: 123456': 'expense EGP 9000 card',
    'تم خصم 90 جنيه من بطاقة 2222 عند نون. رمز العملية: 123456': 'expense EGP 9000 card',
    'Use transaction code 482913 to pay EGP 500 at Noon with card 2222': 'drop',
    'رمز العملية 482913 لشراء بمبلغ 500 جنيه ببطاقة 2222': 'drop',
    // Declined in other words.
    'Your purchase of EGP 90 at Noon with card 2222 was not approved by your bank': 'drop',
    'Purchase of EGP 90 with card 2222 was not completed, this may be due to low balance': 'drop',
    'Payment of EGP 90 at Noon with card 2222 could not be completed': 'drop',
    'Payment of EGP 90 at Noon with card 2222 was not authorized': 'drop',
    'Your payment was not completed and EGP 90 was debited from card 2222':
        '? rejectedButTaken null EGP 9000 card',
    'Refund for failed payment of EGP 90 credited to card 2222': '? kind null EGP 9000 card',
    'Your failed payment of EGP 90 on card 2222 was reversed': '? reversal null EGP 9000 card',
    'Ahmed has paid EGP 200 into your bank account ending 1111': '? kind null EGP 20000 bank',
    'Purchase EGP 90 at Noon card 2222. Refund within 14 days': 'expense EGP 9000 card',
    'Balance after transaction of EGP 90 at Noon on card 2222: EGP 500':
        '? amount expense null card',
    'Card 2222 was charged EGP 90 at Noon. Avl Bal EGP 500': 'expense EGP 9000 card',
    'تم خصم 90 جنيه من بطاقة 2222 عند نون. الرصيد بعد العملية 500 جنيه': 'expense EGP 9000 card',
    // Reversals, however they start.
    'Transaction reversed: EGP 90 card 2222 at Noon': '? reversal null EGP 9000 card',
    'Cancelled: purchase of EGP 90 at Noon with card 2222': '? reversal null EGP 9000 card',
    'عملية ملغاة: شراء بمبلغ 90 جنيه ببطاقة 2222': '? reversal null EGP 9000 card',
    'Hold of EGP 90 on card 2222 was released': '? reversal null EGP 9000 card',
    // Not what they look like.
    'Cash deposit of EGP 1,000 at ATM to your account 1111 was successful':
        '? kind null EGP 100000 bank',
    'تم إيداع 1000 جنيه نقدا في ماكينة الصراف لحسابك 1111': '? kind null EGP 100000 bank',
    'You were paid EGP 200 by Ahmed to account 1111': '? kind null EGP 20000 bank',
    'Ahmed paid you EGP 200 into account 1111': '? kind null EGP 20000 bank',
    'EGP 400 was transferred from your account 5555 to account 1111':
        '? kind null EGP 40000 null',
    'Your available balance after purchase EGP 300 on card 2222 is EGP 5,000':
        '? amount expense null card',
    'الرصيد المتاح بعد شراء 300 جنيه ببطاقة 2222 هو 5000 جنيه': '? amount expense null card',
    'You paid EGP 3000 to your credit card 2222': '? account cardPayment EGP 300000 card',
    'تم دفع 3000 جنيه لبطاقة الائتمان 2222': '? account cardPayment EGP 300000 card',
    'EGP 500 was transferred to your card 2222': '? account cardPayment EGP 50000 card',
    'A fee of EGP 5 was charged on your ATM withdrawal from card 1111': '? kind null EGP 500 bank',
    'Refund of USD 5.00 to card 2222': '? currency refund USD 500 card',
  };
  for (final MapEntry(key: text, value: expected) in cases.entries) {
    test(text, () => expect(say(read(text)), expected));
  }

  test(
    'the shop names it and picks the Category; the day is the message\'s',
    () {
      final draft = read(
        'Your card ending 2222 was charged EGP 250.75 at Zahra Market on 22/12/2026. Available balance EGP 9,100.00',
      ) as MessageDraft;
      expect(draft.title, 'Zahra Market');
      expect(draft.categoryId, 'food');
      expect(draft.day, CalendarDay(2026, 12, 22));
      final arabic = read(
        'تم خصم 90 جنيه من بطاقتك 2222 لدى متجر الزهرة بتاريخ 21/12/2026',
      ) as MessageDraft;
      expect(
        (arabic.title, arabic.day),
        ('متجر الزهرة', CalendarDay(2026, 12, 21)),
      );
    },
  );

  test('a day far from today, or to come, is not believed', () {
    for (final day in ['1/2/2020', '30/12/2026', '45/13/2026']) {
      final draft =
          read('Card 2222 was charged EGP 5 at Shop on $day') as MessageDraft;
      expect(draft.day, today, reason: day);
    }
  });

  test('with no card digits, the one Account the bank\'s name fits', () {
    const text = 'You paid EGP 40.00 at Corner Shop';
    expect(say(read(text, sender: 'NILE')), 'expense EGP 4000 bank');
    expect(say(read(text)), '? account expense EGP 4000 null');
  });

  test('a bank that writes little is read by its name', () {
    for (final (text, want) in [
      ('EGP 90 spent at Noon', 'expense EGP 9000 bank'),
      ('شراء 90 جنيه من نون', 'expense EGP 9000 bank'),
      ('حوالة واردة بمبلغ 500 جنيه من أحمد', 'transferIn EGP 50000 bank'),
      ('خصم 200 جنيه عند نون ببطاقات البنك', '? kind null EGP 20000 bank'),
      ('Deposit EGP 500', '? kind null EGP 50000 bank'),
      ('رسوم 5 جنيه', '? kind null EGP 500 bank'),
      ('Transfer in EGP 500 from Ahmed', 'transferIn EGP 50000 bank'),
      ('You can withdraw up to EGP 20,000 daily', 'drop'),
      ('Enjoy EGP 100 discount on your purchase at Noon', 'drop'),
      ('خصم 100 جنيه على مشترياتك من نون', 'drop'),
      ('وفر 100 جنيه عند الدفع ببطاقتك لدى كارفور', 'drop'),
    ]) {
      expect(say(read(text, sender: 'Nile')), want, reason: text);
      // The same words from a friend's number.
      if (!text.contains('بطاقات')) {
        expect(say(read(text, sender: '+201000')), 'drop', reason: text);
      }
    }
  });

  test('an amount is dropped only for a reason the rules can name', () {
    for (final (text, want) in [
      // Wording the rules don't know.
      ('EGP 90 NOON REF 5512', '? kind null EGP 9000 bank'),
      ('جالك 650 جنيه من أحمد', '? kind null EGP 65000 bank'),
      // An amount they can't read.
      ('Trx Rs.450.75 at Noon', '? amount null null bank'),
      ('Rs 1500 withdrawn at Main St', '? amount withdrawal null bank'),
      ('حركة بقيمة 75 كرونة', '? amount null null bank'),
      // A real payment that has an advert's or a balance's words.
      ('Trx EGP 90 at Offer Store', '? kind null EGP 9000 bank'),
      ('Purchase of EGP 90 at Offer Store', '? kind null EGP 9000 bank'),
      ('Your txn of EGP 90 earned you 10% rewards', '? kind null EGP 9000 bank'),
      ('Wallet balance debited for EGP 10', '? amount null null bank'),
      ('Paid EGP 90 at Offer Store', '? kind null EGP 9000 bank'),
      ('POS purchase at Offer Store EGP 90', '? kind null EGP 9000 bank'),
      ('EGP 90 at Win Market 5% VAT included', '? kind null EGP 9000 bank'),
      ('شراء من متجر العروض بمبلغ 90 جنيه', '? kind null EGP 9000 bank'),
      ('Rs.450.75 spent at Noon', '? amount expense null bank'),
      // An advert or a statement may ask, but is never taken for a payment.
      ('Enjoy 20% off your transaction of EGP 500 or more at Noon', '? kind null EGP 50000 bank'),
      ('استمتع بخصم 20% عند شراء بمبلغ 500 جنيه في كارفور', '? kind null EGP 50000 bank'),
      ('كشف حساب بطاقتك: اجمالي عملية الشراء 5000 جنيه تاريخ الاستحقاق 05/01', '? kind null EGP 500000 bank'),
      // A hotline is not a one-time code.
      ('تم شراء بمبلغ 90 جنيه ببطاقة 1111 عند نون. اتصل 19666 لتاكيد العملية', 'expense EGP 9000 bank'),
      ('Card 1111 charged EGP 90 at Noon. Call 19666 to verify', 'expense EGP 9000 bank'),
      // A balance after the payment is still a balance.
      ('EGP 90 debited from card 1111 at Noon. Balance after amount deducted EGP 500', 'expense EGP 9000 bank'),
      ('شحنت رصيد 200 جنيه من حسابك 1111', '? kind null EGP 20000 bank'),
      // Reasons it can name.
      ('استخدم 448120 لتأكيد دفع 230 جنيه في نون. الكود صالح 5 دقايق', 'drop'),
      ('Use 448120 to confirm a payment of EGP 230', 'drop'),
      ('عمليتك بمبلغ 230 جنيه في نون متمتش عشان الرصيد مش كفاية', 'drop'),
      ('Get 5% cashback on every transaction over EGP 500', 'drop'),
      ('Your OTP is 482913. EGP 90 will be debited', 'drop'),
      ('Your OTP is 482913 to have EGP 500 debited from your card 1111 at Noon', 'drop'),
      ('482913 is your OTP. EGP 500 is being debited from your account', 'drop'),
      ('Enter 482913 to complete your EGP 230 payment', 'drop'),
      ('ادخل 482913 لإتمام دفع 230 جنيه في نون', 'drop'),
      ('Your payment of EGP 90 at Noon did not go through', 'drop'),
      ('Your balance is EGP 500', 'drop'),
      ('Your balance is EGP 500 as of 14.30. Points 1,200', 'drop'),
      ('Your balance is Rs 1,500.00', 'drop'),
      ('رصيدك الحالي 1,250.00', 'drop'),
      ('Your card limit was raised to 50,000', 'drop'),
      ('To report a transaction call 19666', 'drop'),
      ('Our branch opens at 10.00 tomorrow', 'drop'),
      ('Our branch on 26 July St. opens at 9', 'drop'),
    ]) {
      expect(say(read(text, sender: 'Nile')), want, reason: text);
    }
  });

  test('a short code is a business, a phone number is a friend', () {
    const text = 'EGP 90 NOON REF 5512';
    expect(say(read(text, sender: '19555')), '? kind null EGP 9000 null');
    for (final friend in ['+201000000000', '010 0000 0000', '', null]) {
      expect(say(read(text, sender: friend)), 'drop', reason: '$friend');
    }
  });

  test('a Title is the shop and never a number of the message', () {
    for (final (text, title) in [
      ('Card 2222 was charged EGP 5 at Noon Ref 123456789 Call 19666', 'Noon'),
      ('تم خصم 5 جنيه من بطاقة 2222 عند كارفور كود العملية 482913', 'كارفور'),
      ('Card 2222 was charged EGP 5 at Shop 99887766', ''),
      ('Card 2222 was charged EGP 5 at Noon trace 482 913', 'Noon'),
      ('Refund from Noon of EGP 90 credited to card 2222', 'Noon'),
    ]) {
      expect((read(text) as MessageDraft).title, title, reason: text);
    }
  });

  test('amounts are read the same whatever the Number format', () {
    for (final (text, minor) in [
      ('EGP 1.250,50', 125050),
      ('EGP 1,250', 125000),
      ('EGP 1250.5', 125050),
      ('1,000,000 EGP', 100000000),
    ]) {
      final r = read('Card 2222 was charged $text at Shop') as MessageDraft;
      expect(r.amount, Money(minor, 'EGP'), reason: text);
    }
  });

  test('a typed line is not a bank message', () {
    for (final line in [
      '85 coffee cash',
      'taxi 60 yesterday',
      '٨٥ قهوة كاش',
      'حساب المطعم 1500',
      '85 coffee card 1111',
      '85 EGP coffee card 1111',
      'تم دفع 200 قهوة كاش',
    ]) {
      expect(isBankMessage(line), isFalse, reason: line);
    }
    expect(isBankMessage('Card **2222 was charged EGP 5 at Shop'), isTrue);
    expect(isBankMessage('482913 is your verification code'), isTrue);
  });
}
