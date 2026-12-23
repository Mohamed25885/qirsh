import 'dart:math';

import 'calendar_day.dart';
import 'money.dart';
import 'ocr.dart';
import 'receipt_reading.dart';

/// One row of the receipt: its lines at the same height, from left to right.
typedef _Row = ({double y, double height, List<String> parts, String text});

final _strong = RegExp(
  r'balance\s*due|final|total\s*due|grand|net\s*total|toplam|thanh\s*to|'
  r'montant\s*reel|amount\s*due|الصافي|صافي|النهائي|المستحق|الكلي',
);
final _weak = RegExp(
  r'total|montant|gesamt|jumlah|summe|اجمالي|الاجمال|المجموع|المطلوب',
);
final _not = RegExp(
  r'sub\s*-?\s*t[oa]ta|with\s*o?ut|excl|cash|tender|t.?rdored|paid|deliver|'
  r'shipping|previous|نقد|المدفوع|توصيل|total\s*item|discount|net\s*sales|'
  r'change|vat|tax|kdv|topkdv|عدد|خصم|ضريبة|خدمة|الباقي|المتبقي',
);
final _amount = RegExp(
  r'(?<![\d/:.-])\d{1,3}(?:[.,\s]\d{3})+(?:[.,]\d{1,2})?(?![\d/:])|'
  r'(?<![\d/:.-])\d+[.,]\d{1,2}(?![\d/:.])|'
  r'(?<![\d/:.-])\d{1,6}(?![\d/:.])',
);
const _month = '(?:jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)[a-z]*';
const _months = [
  'jan', 'feb', 'mar', 'apr', 'may', 'jun', //
  'jul', 'aug', 'sep', 'oct', 'nov', 'dec',
];
final _date = RegExp(
  '\\d{1,2}[ ]?[ .-]?[ ]?$_month'
  r"\.?,?[ .-]?[ ]?'?\d{2,4}\b"
  '|\\b$_month'
  r"\.?[ ]?\d{1,2}(?:st|nd|rd|th)?[ ]?[,' ][ ]?'?\d{2,4}\b"
  r'|\d{1,4}[ ]?[/.-][ ]?\d{1,2}[ ]?[/.-][ ]?\d{2,4}',
  caseSensitive: false,
);
final _currencies = {
  for (final MapEntry(:key, :value) in {
    'EGP': r'\bEGP\b|\bLE\b|ج\.?م|جنيه',
    'EUR': r'\bEUR\b|€',
    'CHF': r'\bCHF\b',
    'VND': r'\bVND\b|₫|VNĐ|thanh to|hoá đơn|hóa đơn',
    'MYR': r'\bRM\b|\bMYR\b|ringgit|sdn bhd',
    'TRY': r'\bTRY\b|₺|\bTL\b|toplam|topkdv',
    'USD': r'\bUSD\b',
    'THB': r'\bTHB\b|฿',
    'IDR': r'\bIDR\b|\bRp\b',
  }.entries)
    key: RegExp(value, caseSensitive: false),
};
final _marked = RegExp(r'EGP|EUR|CHF|€|₫|\bRM\b');
final _heading = RegExp(
  r'سعر|كمي|الصنف|العدد|البيان|\bqty\b|quantity|price|description|\bitems?\b',
);
final _subtotal = RegExp(
  r'sub\s*-?\s*t[oa]ta|net\s*(?:sales|total)|with\s*o?ut|excl|قبل',
);
final _extra = RegExp(
  r'tax|vat|service|deliver|shipping|discount|\btip\b|kdv|خصم|ضريب|خدمة|شحن|توصيل',
);
final _notExtra = RegExp(r'total|incl|no\b|number|reg');
final _letters = RegExp(r'\p{L}', unicode: true);
final _arabic = RegExp('[\u0621-\u064a]');

/// What a receipt says, from the lines OCR read on it (ADR 0052). [readings]
/// are the same photo read more than once, for its Latin and its Arabic text.
/// What isn't clear is left out: the user fills it in.
///
/// The total's rules are those of docs/research/0006, which were measured on
/// real receipts: change them only with a new measurement.
ReceiptDraft? readReceipt(
  List<List<OcrLine>> readings, {
  required String home,
  required CalendarDay today,
}) {
  final byReading = [for (final lines in readings) _rows(lines)];
  final rows = [for (final r in byReading) ...r];
  if (rows.isEmpty) return null;
  final text = rows.map((r) => r.text).join('\n');
  final currency =
      _currencies.entries
          .where((c) => c.key != home && c.value.hasMatch(text))
          .firstOrNull
          ?.key ??
      home;
  final total = _total(rows, large: text.contains('VND'));
  // The reading that got more of the items; in Arabic only if it saw Arabic.
  final items = [for (final r in byReading) _items(r, total)]
      .fold(<String>[], (best, i) => i.length > best.length ? i : best);
  final draft = ReceiptDraft(
    title: _shop(byReading),
    description: items.isEmpty ? null : items.join('\n'),
    amount: total == null
        ? null
        : Money(
            (total * pow(10, Money.decimalsOf(currency))).round(),
            currency,
          ),
    day: _day(text, today),
  );
  return draft.title == null &&
          draft.description == null &&
          draft.amount == null &&
          draft.day == null
      ? null
      : draft;
}

/// Lines at one height make a row. The photo is straightened first: on a
/// tilted one a label and its amount are at different heights. The long lines
/// tell the tilt.
List<_Row> _rows(List<OcrLine> lines) {
  final slopes = [
    for (final l in lines)
      if (l.width > 4 * l.height) l.slope,
  ]..sort();
  final tilt = slopes.isEmpty ? 0.0 : slopes[slopes.length ~/ 2];
  final level = [
    for (final l in lines)
      (
        left: l.x - l.width / 2,
        y: l.y - tilt * l.x,
        height: max(8.0, l.height),
        text: _plain(l.text),
      ),
  ]..sort((a, b) => a.y.compareTo(b.y));
  final rows = <({double y, double height, List<(double, String)> parts})>[];
  for (final l in level) {
    final last = rows.lastOrNull;
    if (last != null &&
        (l.y - last.y).abs() <= .5 * max(l.height, last.height)) {
      last.parts.add((l.left, l.text));
    } else {
      rows.add((y: l.y, height: l.height, parts: [(l.left, l.text)]));
    }
  }
  return [
    for (final r in rows)
      if ([for (final p in r.parts..sort((a, b) => a.$1.compareTo(b.$1))) p.$2]
          case final parts)
        (y: r.y, height: r.height, parts: parts, text: parts.join(' ')),
  ];
}

/// Western digits, and one spelling of the Arabic letters OCR mixes up.
String _plain(String text) => Money.normaliseDigits(text)
    // The Arabic decimal mark, misread.
    .replaceAll(RegExp(r'(?<=\d)،(?=\d)'), ',')
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll('ى', 'ي')
    .replaceAll('ـ', '');

/// Without its dates; "12 40€" is 12.40; "390,0000" is a misread number, so it
/// says nothing.
String _tidy(String text) => text
    .replaceAll(_date, ' ')
    .replaceAllMapped(
      RegExp(r'(?<![\d.,])(\d{1,4}) (\d{2})(?=\s?€)'),
      (m) => '${m[1]}.${m[2]}',
    )
    .replaceAll(RegExp(r'(?<![\d.,])\d{1,3},\d{4,}(?![\d.,])'), ' ');

/// Up to two digits after the last mark are cents; any other mark groups
/// thousands.
double _number(String text) {
  final digits = text.replaceAll(RegExp(r'\s'), '');
  final cents = RegExp(r'[.,](\d{1,2})$').firstMatch(digits);
  final whole = (cents == null ? digits : digits.substring(0, cents.start))
      .replaceAll(RegExp('[.,]'), '');
  return _round(
    double.parse(whole.isEmpty ? '0' : whole) +
        (cents == null ? 0 : int.parse(cents[1]!) / pow(10, cents[1]!.length)),
  );
}

double _round(double v) => (v * 100).round() / 100;

List<double> _numbers(String tidy) => [
  for (final m in _amount.allMatches(tidy)) _number(m[0]!),
];

/// Below this nothing says the number is a total, so it isn't offered as one.
const _sure = 3;

double? _total(List<_Row> rows, {required bool large}) {
  final scores = <double, int>{}, seen = <double, int>{};
  for (final (i, row) in rows.indexed) {
    final clean = _tidy(row.text), values = _numbers(clean);
    final lower = row.text.toLowerCase();
    final cents = RegExp(r'\d[.,]\d\d(?!\d)').hasMatch(clean);
    // A label may stand on the row above its amount.
    final above = i == 0 ? null : rows[i - 1];
    final labels = [
      lower,
      if (above != null &&
          above.y <= row.y &&
          !_amount.hasMatch(above.text) &&
          !_heading.hasMatch(above.text.toLowerCase()) &&
          !_weak.hasMatch(lower) &&
          !_strong.hasMatch(lower))
        above.text.toLowerCase(),
    ];
    for (final v in values) {
      if (v == 0) continue;
      seen[v] = (seen[v] ?? 0) + 1;
      var score = _marked.hasMatch(row.text) ? 2 : 0;
      for (var label in labels) {
        // "Total incl. tax" is the total, not the tax.
        label = label.replaceAll(
          RegExp(
            r'(?<=l)\s*\(?\s*(?:incl\w*|شامل)\.?\s*(?:of\s*)?'
            r'(?:tax|vat|الضريبة)\w*\)?',
          ),
          ' final ',
        );
        if (v != v.truncate() || cents) {
          label = label.replaceAll(RegExp(r'total\s*item\w*'), 'total');
        }
        if (_not.hasMatch(label)) {
          score -= 2;
        } else if (_strong.hasMatch(label)) {
          score += 5;
        } else if (_weak.hasMatch(label)) {
          score += 3;
        }
      }
      final before = scores[v];
      if (before == null) {
        scores[v] = score + (RegExp(r'\d[.,]\d').hasMatch(clean) ? 1 : 0);
      } else {
        scores[v] = max(
          before,
          score + (RegExp(r'[.,]\d').hasMatch(clean) ? 1 : 0),
        );
      }
    }
  }
  if (scores.isEmpty) return null;
  final (:sums, :extras) = _sums(rows);
  final biggest = scores.keys
      .where((v) => v < 1e6 && v != v.truncate())
      .fold(0.0, max);
  for (final v in scores.keys.toList()) {
    scores[v] =
        scores[v]! +
        min<int>(seen[v]! - 1, 2) -
        (v < 1e6 || large ? 0 : 5) +
        (sums.contains(v) && !extras.contains(v) ? 4 : 0) -
        (v <= 20 && v == v.truncate() && biggest > 5 * v ? 6 : 0);
  }
  final best = scores.entries.reduce(
    (a, b) => b.value > a.value || b.value == a.value && b.key > a.key ? b : a,
  );
  return best.value < _sure ? null : best.key;
}

/// A receipt checks itself: its subtotal, plus or minus tax, service, delivery
/// and discount, is its total.
({Set<double> sums, Set<double> extras}) _sums(List<_Row> rows) {
  final subtotals = <double>{}, extras = <double>{};
  for (final row in rows) {
    final label = row.text.toLowerCase();
    final value = _numbers(_tidy(row.text)).lastOrNull;
    if (value == null || value == 0) continue;
    if (_subtotal.hasMatch(label)) {
      subtotals.add(value);
    } else if (_extra.hasMatch(label) && !_notExtra.hasMatch(label)) {
      extras.add(value);
    }
  }
  var sums = {...subtotals};
  for (final x in (extras.toList()..sort()).take(6)) {
    sums = {
      for (final s in sums) ...[s, _round(s + x), _round(s - x)],
    };
  }
  return (sums: sums.difference(subtotals), extras: extras);
}

/// The first date that can be one. Day before month, as most of the world
/// prints it, unless only the other way makes a day that has come.
CalendarDay? _day(String text, CalendarDay today) {
  for (final m in _date.allMatches(text)) {
    final day = _parseDay(m[0]!.toLowerCase(), today);
    if (day != null) return day;
  }
  return null;
}

CalendarDay? _parseDay(String text, CalendarDay today) {
  final n = [for (final d in RegExp(r'\d+').allMatches(text)) int.parse(d[0]!)];
  final name = RegExp(_month).firstMatch(text)?[0];
  final List<(int, int, int)> ways;
  if (name != null) {
    if (n.length < 2) return null;
    ways = [(n[1], _months.indexOf(name.substring(0, 3)) + 1, n[0])];
  } else {
    if (n.length < 3) return null;
    ways = n[0] > 31
        ? [(n[0], n[1], n[2])]
        : [(n[2], n[1], n[0]), (n[2], n[0], n[1])];
  }
  for (final (y, month, day) in ways) {
    final year = y < 100 ? y + 2000 : y;
    if (year < 2010 || month < 1 || month > 12 || day < 1 || day > 31) continue;
    final date = DateTime.utc(year, month, day);
    if (date.month != month) continue;
    final found = CalendarDay(year, month, day);
    if (found <= today) return found;
  }
  return null;
}

/// The items as printed: rows with words and an amount, above the total. Tax,
/// totals and payment are not items.
List<String> _items(List<_Row> rows, double? total) {
  final items = <String>[];
  for (final row in rows) {
    // An Arabic row is read from the right.
    final text = _arabic.hasMatch(row.text)
        ? row.parts.reversed.join(' ')
        : row.text;
    final lower = text.toLowerCase();
    final values = _numbers(_tidy(text));
    if (values.isEmpty || _date.hasMatch(text)) continue;
    if (_weak.hasMatch(lower) ||
        _strong.hasMatch(lower) ||
        _subtotal.hasMatch(lower)) {
      if (items.isNotEmpty) break;
      continue;
    }
    if (_not.hasMatch(lower) ||
        _letters.allMatches(text).length < 3 ||
        values.last == 0 ||
        // An item has a price at its end, with cents or on a short number.
        !RegExp(
          r'\d[^\p{L}\d]*(?:EGP|LE|€|ج\.?م)?[^\p{L}\d]*$',
          unicode: true,
        ).hasMatch(text) ||
        total != null && values.last > total) {
      continue;
    }
    items.add(text.trim());
  }
  return items;
}

final _notShop = RegExp(
  r'receipt|invoice|welcome|tel|phone|date|order|table|cashier|www|http|'
  r'فاتورة|ايصال|اهلا|مرحبا|تليفون|هاتف|تاريخ|طاولة|كاشير|ضريب|سجل',
);

/// The shop's name is the largest of the first rows with words and no number.
String? _shop(List<List<_Row>> readings) {
  final names = [
    for (final rows in readings)
      for (final r in rows.take(5).takeWhile((r) => !_amount.hasMatch(r.text)))
        if (_letters.allMatches(r.text).length >= 3 &&
            !_notShop.hasMatch(r.text.toLowerCase()))
          r,
  ];
  if (names.isEmpty) return null;
  // The Latin reading turns Arabic into nonsense letters, so Arabic wins.
  final arabic = names.where((r) => _arabic.hasMatch(r.text)).toList();
  return (arabic.isEmpty ? names : arabic)
      .reduce((a, b) => b.height > a.height ? b : a)
      .text
      .trim();
}
