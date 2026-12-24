import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:qirsh/domain/bill_split.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/features/split/split_message.dart';

/// Abou Tarek: 340.00 of dishes, 14% tax on it, Omar paid a 50.00 deposit.
final bill = BillSplit(
  currency: 'EGP',
  day: CalendarDay(2026, 12, 19),
  title: 'Abou Tarek',
  taxBp: 1400,
  serviceBp: 0,
  people: const [SplitPerson('o', 'Omar'), SplitPerson('s', 'Sara')],
  dishes: const [
    SplitDish(
      name: 'Koshary',
      price: 18000,
      quantity: 2,
      eaters: [splitMe, 'o'],
    ),
    SplitDish(
      name: 'Feteer',
      price: 16000,
      eaters: ['o', 's'],
      percents: {'o': 25, 's': 75},
    ),
  ],
  deposit: 5000,
  depositBy: 'o',
);

void main() {
  setUpAll(initializeDateFormatting);

  String said(
    BillSplit split, {
    String language = 'en',
    bool arabicIndic = false,
    String? only,
  }) => splitMessage(
    split,
    jsonDecode(File('assets/translations/$language.json').readAsStringSync())
        as Map<String, Object?>,
    language: language,
    arabicIndic: arabicIndic,
    only: only,
  ).replaceAll(RegExp('[\u200e\u200f\u2066-\u2069]'), '');

  test('the whole bill: dishes, extras, total and what the others pay', () {
    expect(said(bill), '''
Abou Tarek · Sat, Dec 19
Koshary ×2 180.00
Feteer 160.00
Tax 47.60
Total EGP 387.60

Omar EGP 98.20 · Paid EGP 50.00 deposit
Sara EGP 136.80''');
  });

  test('the shares in it, and the user\'s, are the calculated ones', () {
    final shares = bill.shares;
    expect(shares.toPay('o').minorUnits, 9820);
    expect(shares.toPay('s').minorUnits, 13680);
    expect(said(bill, only: splitMe), endsWith('Me EGP 102.60'));
  });

  test('when someone else paid, the user\'s share is in it too', () {
    expect(said(bill.copyWith(payer: 'o')), contains('\nMe EGP 102.60\nOmar'));
  });

  test('one person\'s share has their dishes, and their part of a Partial '
      'Split', () {
    expect(said(bill, only: 'o'), '''
Abou Tarek · Sat, Dec 19
Koshary ×2
Feteer · 25%

Omar EGP 98.20 · Paid EGP 50.00 deposit''');
  });

  test(
    'every line says its direction, for apps that take it from the text',
    () {
      for (final (language, mark) in [('en', '\u200e'), ('ar', '\u200f')]) {
        final text = splitMessage(
          bill,
          jsonDecode(
            File('assets/translations/$language.json').readAsStringSync(),
          ) as Map<String, Object?>,
          language: language,
        );
        for (final line in text.split('\n')) {
          expect(line.isEmpty || line.startsWith(mark), isTrue, reason: line);
        }
      }
    },
  );

  test('someone whose deposit was more gets money back', () {
    expect(
      said(bill.copyWith(deposit: 20000), only: 'o'),
      endsWith('Omar · Gets back EGP 51.80 · Paid EGP 200.00 deposit'),
    );
  });

  test('a receipt that is a little off says by how much', () {
    expect(said(bill.copyWith(rounding: 20)), contains('\nRounding 0.20\n'));
  });

  test('a bill with no place, a discount', () {
    expect(
      said(bill.copyWith(title: '', discount: 1000)),
      allOf(startsWith('Shared bill · '), contains('\nDiscount -10.00\n')),
    );
  });

  test('in Arabic, with Arabic-Indic digits when that setting is on', () {
    expect(said(bill, language: 'ar'), '''
Abou Tarek · السبت، 19 ديسمبر
Koshary ×2 180.00
Feteer 160.00
الضريبة 47.60
الإجمالي EGP 387.60

Omar EGP 98.20 · دفع عربون EGP 50.00
Sara EGP 136.80''');
    final arabic = said(bill, language: 'ar', arabicIndic: true);
    expect(arabic, contains('Koshary ×٢ ١٨٠٫٠٠'));
    expect(arabic, contains('Sara EGP ١٣٦٫٨٠'));
    expect(arabic, isNot(contains(RegExp('[0-9]'))));
    expect(said(bill, arabicIndic: true), said(bill));
  });
}
