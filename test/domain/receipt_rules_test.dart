import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/ocr.dart';
import 'package:qirsh/domain/receipt_reading.dart';
import 'package:qirsh/domain/receipt_rules.dart';

/// Every receipt here is invented.

/// Lines as OCR gives them: one row each, `|` between what stands apart, the
/// first one printed larger. [tilt] leans the whole photo.
List<OcrLine> page(List<String> rows, {double tilt = 0}) => [
  for (final (i, row) in rows.indexed)
    for (final (j, text) in row.split('|').indexed)
      (
        x: 100.0 + 300 * j,
        y: 40.0 * i + tilt * (100 + 300 * j),
        width: 200,
        height: i == 0 ? 30 : 20,
        slope: tilt,
        text: text,
      ),
];

ReceiptDraft? read(
  List<String> latin, {
  List<String>? arabic,
  double tilt = 0,
  String home = 'EGP',
}) => readReceipt(
  [page(latin, tilt: tilt), if (arabic != null) page(arabic, tilt: tilt)],
  home: home,
  today: CalendarDay(2026, 12, 23),
);

void main() {
  const cafe = [
    'BLUE CUP',
    'Date 11/12/2026',
    'Latte|70.00',
    'Cheesecake|95.50',
    'Subtotal|165.50',
    'VAT|23.17',
    'Total|188.67',
    'Cash|200.00',
    'Change|11.33',
  ];

  test('a plain receipt', () {
    final r = read(cafe)!;
    expect(r.title, 'BLUE CUP');
    expect(r.amount, Money(18867, 'EGP'));
    expect(r.day, CalendarDay(2026, 12, 11));
    expect(r.description, 'Latte 70.00\nCheesecake 95.50');
  });

  test('a tilted photo keeps a label with its amount', () {
    expect(read(cafe, tilt: .12)!.amount, Money(18867, 'EGP'));
  });

  test('an Arabic receipt: names on the right, prices on the left', () {
    // OCR reads the Arabic decimal mark as a comma now and then.
    final r = read(
      ['ojlS', 'O.,', 'μO...', 'O...'],
      arabic: [
        'كشري النيل',
        '٥٠٫٠٠|كشري كبير',
        '٣٥،٠٠|عصير قصب',
        '٨٥،٠٠|الإجمالي',
      ],
    )!;
    expect(r.title, 'كشري النيل');
    expect(r.amount, Money(8500, 'EGP'));
    expect(r.description, 'كشري كبير 50.00\nعصير قصب 35,00');
  });

  final totals = <String, (List<String>, Money?)>{
    'the label may be on the row above': (
      ['SHOP', 'Grand Total', '1,250.00'],
      Money(125000, 'EGP'),
    ),
    'subtotal plus tax is the total, though its label is unreadable': (
      ['SHOP', 'Subtotal|100.00', 'Tax|14.00', 'Tofal|114.00'],
      Money(11400, 'EGP'),
    ),
    'total incl. tax is the total': (
      ['SHOP', 'Tax|14.00', 'Total (incl. VAT)|114.00'],
      Money(11400, 'EGP'),
    ),
    'the number of items is not the total': (
      ['SHOP', 'Bread|45.00', 'Total items|3', 'Total|45.00'],
      Money(4500, 'EGP'),
    ),
    'euros, with small raised cents': (
      ['CAFE', 'Total|87 50€'],
      Money(8750, 'EUR'),
    ),
    'dong have no cents': (
      ['QUAN PHO', 'Pho bo|75.000', 'Thanh toan VND|150.000'],
      Money(150000, 'VND'),
    ),
    'nothing says which number is the total': (
      ['SHOP', 'Bread|45.00', 'Milk|30.00'],
      null,
    ),
    'a phone number and a date are not amounts': (
      ['SHOP', 'Tel 02-555-0100', '11/12/2026'],
      null,
    ),
  };
  for (final MapEntry(key: name, value: (rows, total)) in totals.entries) {
    test('total: $name', () => expect(read(rows)?.amount, total));
  }

  final days = <String, CalendarDay?>{
    '11/12/2026': CalendarDay(2026, 12, 11),
    '2026-12-05': CalendarDay(2026, 12, 5),
    '05.12.26': CalendarDay(2026, 12, 5),
    // Only month first makes a day that has come.
    '12/20/2026': CalendarDay(2026, 12, 20),
    '7 Nov 2026': CalendarDay(2026, 11, 7),
    "Nov 7, 2026": CalendarDay(2026, 11, 7),
    '٠٧/١١/٢٠٢٦': CalendarDay(2026, 11, 7),
    '31/02/2026': null,
    '11/12/2062': null,
  };
  for (final MapEntry(key: text, value: day) in days.entries) {
    test('date: $text', () {
      expect(read(['SHOP', text, 'Total|45.00'])!.day, day);
    });
  }

  test('home is used when the receipt names no currency', () {
    expect(read(cafe, home: 'USD')!.amount, Money(18867, 'USD'));
    expect(
      read(['SHOP', 'Total EGP|45.00'], home: 'USD')!.amount,
      Money(4500, 'EGP'),
    );
  });

  test('nothing to read', () {
    expect(
      readReceipt([[], []], home: 'EGP', today: CalendarDay(2026, 1, 1)),
      isNull,
    );
    expect(read(['--', '|']), isNull);
  });
}
