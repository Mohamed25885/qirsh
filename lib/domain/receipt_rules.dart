import 'dart:math';

import 'bill_split.dart';
import 'calendar_day.dart';
import 'language_model.dart';
import 'money.dart';
import 'ocr.dart';
import 'receipt_reading.dart';

/// One row of the receipt: its lines at the same height, from left to right.
/// [text] is spelled one way, to match; [printed] is as it was read.
typedef _Row = ({double y, double height, String text, String printed});

final _strong = RegExp(
  r'balance\s*due|final|total\s*due|grand\s*t[o0a]|net\s*total|toplam|thanh\s*to|'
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
const _month =
    '(?:jan(?:uary)?|feb(?:ruary)?|mar(?:ch)?|apr(?:il)?|may|june?|july?|'
    'aug(?:ust)?|sept?(?:ember)?|oct(?:ober)?|nov(?:ember)?|dec(?:ember)?)'
    '(?![a-z])';
const _months = [
  'jan', 'feb', 'mar', 'apr', 'may', 'jun', //
  'jul', 'aug', 'sep', 'oct', 'nov', 'dec',
];
final _date = RegExp(
  '\\d{1,2}[ ]?[ ./-]?[ ]?$_month'
  r"\.?,?[ ./-]?[ ]?'?\d{2,4}\b"
  '|\\b$_month'
  r"\.?[ ]?\d{1,2}(?:st|nd|rd|th)?[ ]?[,' ][ ]?'?\d{2,4}\b"
  r'|\d{1,4}[ ]?(?<mark>[/.-])[ ]?\d{1,2}[ ]?\k<mark>[ ]?\d{2,4}',
  caseSensitive: false,
);

/// How a receipt names its currency. A code that is also a word, or part of a
/// name, counts only beside a number.
final _currencies = {
  for (final MapEntry(:key, :value) in {
    'EGP': r'\bEGP\b|\bL\.?E\b\.?\s*\d|\d\s*L\.?E\b|ج\.?م|جنيه',
    'EUR': r'\bEUR\b|€',
    'CHF': r'\bCHF\b',
    'VND': r'\bVND\b|₫|VNĐ|[Tt]hanh to|THANH TO|[Hh]o[áó]a? đơn',
    'MYR': r'\bMYR\b|\bRM\s*\d|[Rr]inggit|(?:sdn|Sdn|SDN) (?:bhd|Bhd|BHD)',
    'TRY': r'₺|\bT(?:RY|L)\s*\d|\d\s*T(?:RY|L)\b|[Tt]oplam|TOPLAM|TOPKDV',
    'THB': r'\bTHB\b|฿',
    'IDR': r'\bIDR\b|\bRp\.?\s*\d',
    'SAR': r'\bSAR\b|ر\.س',
    'AED': r'\bAED\b|د\.ا',
    'KWD': r'\bKWD\b|د\.ك',
    'BHD': r'\bBHD\b',
    'OMR': r'\bOMR\b',
    'JOD': r'\bJOD\b',
    'QAR': r'\bQAR\b',
    'GBP': r'\bGBP\b|£',
    // Many countries write $: any other name goes first.
    'USD': r'\bUSD\b|\$',
  }.entries)
    key: RegExp(value),
};

/// [home] when [text] names it or names none it knows.
String? _named(String text, String home) {
  final named = [
    for (final MapEntry(:key, :value) in _currencies.entries)
      if (value.hasMatch(text)) key,
  ];
  return named.contains(home) ? home : named.firstOrNull;
}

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
/// The total's weights come from the OCR research of December 2026, which
/// measured them on real receipts: change them only with a new measurement.
ReceiptDraft? readReceipt(
  List<List<OcrLine>> readings, {
  required String home,
  required CalendarDay today,
}) {
  final byReading = [for (final lines in readings) _rows(lines)];
  final rows = [for (final r in byReading) ...r];
  if (rows.isEmpty) return null;
  final text = rows.map((r) => r.text).join('\n');
  final guess = _named(text, home) ?? home;
  final decimals = Money.decimalsOf(guess);
  final total = _total(
    rows,
    decimals,
    large: const {'VND', 'IDR'}.contains(guess),
  );
  // The total's own row knows best.
  final currency = total == null
      ? guess
      : _named(
              [
                for (final r in rows)
                  if (_numbers(_tidy(r.text), decimals).contains(total)) r.text,
              ].join('\n'),
              home,
            ) ??
            guess;
  // The reading that got more of the items; in Arabic only if it saw Arabic.
  final items = [for (final r in byReading) _items(r, total, decimals)]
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
    currency: currency,
  );
  return draft.isEmpty ? null : draft;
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
        text: l.text,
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
  return [for (final r in rows) _row(r.y, r.height, r.parts)];
}

_Row _row(double y, double height, List<(double, String)> parts) {
  parts.sort((a, b) => a.$1.compareTo(b.$1));
  final texts = [for (final p in parts) p.$2];
  final text = _plain(texts.join(' '));
  return (
    y: y,
    height: height,
    text: text,
    // An Arabic row is read from the right.
    printed: (_arabic.hasMatch(text) ? texts.reversed : texts).join(' ').trim(),
  );
}

/// Western digits, and one spelling of the Arabic letters OCR mixes up.
String _plain(String text) =>
    _digits(text)
        .replaceAll(RegExp('[أإآ]'), 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ـ', '');

String _digits(String text) => Money.normaliseDigits(text)
    // The Arabic reader also knows the Persian digits.
    .replaceAllMapped(RegExp('[۰-۹]'), (m) => '${m[0]!.codeUnitAt(0) - 0x6f0}')
    // The Arabic decimal mark, misread.
    .replaceAll(RegExp(r'(?<=\d)،(?=\d)'), ',');

/// Without its dates; "87 50€" is 87.50; "120,0000" is a misread number, so it
/// says nothing.
String _tidy(String text) => text
    .replaceAll(_date, ' ')
    .replaceAllMapped(
      RegExp(r'(?<![\d.,])(\d{1,4}) (\d{2})(?=\s?€)'),
      (m) => '${m[1]}.${m[2]}',
    )
    .replaceAll(RegExp(r'(?<![\d.,])\d{1,3},\d{4,}(?![\d.,])'), ' ');

/// Up to two digits after the last mark are cents, or three in a currency that
/// has three [decimals]; any other mark groups thousands.
double _number(String text, int decimals) {
  final digits = text.replaceAll(RegExp(r'\s'), '');
  final cents = RegExp(decimals == 3 ? r'[.,](\d{1,3})$' : r'[.,](\d{1,2})$')
      .firstMatch(digits);
  final whole = (cents == null ? digits : digits.substring(0, cents.start))
      .replaceAll(RegExp('[.,]'), '');
  return _round(
    double.parse(whole.isEmpty ? '0' : whole) +
        (cents == null ? 0 : int.parse(cents[1]!) / pow(10, cents[1]!.length)),
  );
}

double _round(double v) => (v * 1000).round() / 1000;

List<double> _numbers(String tidy, int decimals) => [
  for (final m in _amount.allMatches(tidy)) _number(m[0]!, decimals),
];

/// Below this nothing says the number is a total, so it isn't offered as one.
const _sure = 3;

double? _total(List<_Row> rows, int decimals, {required bool large}) {
  final scores = <double, int>{}, seen = <double, int>{};
  // Those something calls the total. A score alone can come from a price.
  final called = <double>{};
  for (final (i, row) in rows.indexed) {
    final clean = _tidy(row.text), values = _numbers(clean, decimals);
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
            r'(?<=[lيع])\s*\(?\s*(?:incl\w*|شامل)\.?\s*(?:of\s*)?'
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
          called.add(v);
        } else if (_weak.hasMatch(label)) {
          score += 3;
          called.add(v);
        }
      }
      if (RegExp(r'\d[.,]\d').hasMatch(clean)) score++;
      scores[v] = max(scores[v] ?? score, score);
    }
  }
  if (scores.isEmpty) return null;
  final (:sums, :extras) = _sums(rows, decimals);
  called.addAll(sums.difference(extras));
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
  scores.removeWhere((v, _) => !called.contains(v));
  if (scores.isEmpty) return null;
  final best = scores.entries.reduce(
    (a, b) => b.value > a.value || b.value == a.value && b.key > a.key ? b : a,
  );
  return best.value < _sure ? null : best.key;
}

/// A receipt checks itself: its subtotal, plus or minus tax, service, delivery
/// and discount, is its total.
({Set<double> sums, Set<double> extras}) _sums(List<_Row> rows, int decimals) {
  final subtotals = <double>{}, extras = <double>{};
  for (final row in rows) {
    final label = row.text.toLowerCase();
    final value = _numbers(_tidy(row.text), decimals).lastOrNull;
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
List<String> _items(List<_Row> rows, double? total, int decimals) {
  final items = <String>[];
  for (final row in rows) {
    final text = _plain(row.printed);
    final lower = text.toLowerCase();
    final values = _numbers(_tidy(text), decimals);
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
    items.add(row.printed);
  }
  return items;
}

final _notShop = RegExp(
  r'\b(?:receipt|invoice|welcome|tel|phone|date|order|table|cashier|www|https?)\b|'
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
      .printed;
}

/// The receipt as text for a language model: one line per row. Where both
/// readers saw the same line, the Arabic one's is kept if it has Arabic.
String receiptText(List<List<OcrLine>> readings) {
  final lines = <OcrLine>[];
  for (final line in [for (final r in readings) ...r]) {
    final same = lines.indexWhere(
      (l) => (l.x - line.x).abs() < 4 && (l.y - line.y).abs() < 4,
    );
    if (same < 0) {
      lines.add(line);
    } else if (_arabic.hasMatch(line.text)) {
      lines[same] = line;
    }
  }
  return [for (final r in _rows(lines)) r.printed].join('\n');
}

/// What the research of December 2026 asked, with its example.
String receiptQuestion(String text) => '''
This is the text of one receipt, read by OCR and laid out as on the paper. The OCR makes mistakes. A label and its amount can be one line apart. Arabic is read from right to left.
Find the final amount to pay (not a subtotal, tax, service, cash or change), the date, the currency and the name of the shop. Copy them exactly from the text. Use "" for anything that is not there.
Reply with only this JSON: {"total":"","date":"","currency":"","shop":""}

Example receipt:
Green Corner
فاتورة رقم 118 04/02/2025
شاي 2 30.00
كيك 1 45.00
المجموع 75.00
خدمة 12% 9.00
الاجمالي النهائي 84.00 جنيه
Answer: {"total":"84.00","date":"04/02/2025","currency":"EGP","shop":"Green Corner"}

Receipt:
$text''';

/// What a language model's [answer] says about the receipt in [text]. Only
/// what is printed there counts: a model can make things up. [currency] is
/// what the rules found.
ReceiptDraft? receiptAnswer(
  String answer,
  String text, {
  required String currency,
  required CalendarDay today,
}) {
  final said = jsonIn(answer);
  if (said == null) return null;
  String field(String name) => fieldOf(said, name);
  final rows = [for (final r in text.split('\n')) _plain(r)];
  final code = field('currency').toUpperCase();
  final paidIn =
      _currencies.containsKey(code) &&
          _currencies[code]!.hasMatch(rows.join('\n'))
      ? code
      : currency;
  final decimals = Money.decimalsOf(paidIn);
  final total = _numbers(_tidy(_plain(field('total'))), decimals).singleOrNull;
  final printed =
      total != null &&
      total > 0 &&
      rows.any((r) => _numbers(_tidy(r), decimals).contains(total));
  final date = _day(_plain(field('date')), today);
  final draft = ReceiptDraft(
    amount: printed ? Money((total * pow(10, decimals)).round(), paidIn) : null,
    // The same day must be readable on the receipt.
    day: date != null && rows.any((r) => _allDays(r, today).contains(date))
        ? date
        : null,
    title: nameIn(text, field('shop')),
  );
  return draft.isEmpty ? null : draft;
}

Set<CalendarDay> _allDays(String text, CalendarDay today) => {
  for (final m in _date.allMatches(text))
    ?_parseDay(m[0]!.toLowerCase(), today),
};

/// The price a line ends in. A space doesn't group thousands here: "Pizza 2
/// 150.00" is two of them.
final _price = RegExp(
  r'(?<![\d/:.,-])(\d{1,3}(?:[.,]\d{3})+(?:[.,]\d{1,2})?|\d+[.,]\d{1,2}|\d{1,6})'
  r'\s*(?:[A-Z]{3}|LE|€|\$|ج\.?\s?م)?[^\p{L}\d]*$',
  unicode: true,
);

/// "Table 12 Persons # 3" is no dish, "Table water 20" is.
final _seating = RegExp(
  r'^(?:[^\p{L}\d]*(?:table|persons?|guests?|طاول[ةه]|(?:ال)?افراد)'
  r'[^\p{L}\d]*\d+)+[^\p{L}\d]*$',
  caseSensitive: false,
  unicode: true,
);

/// A number on its own, not in a word as in "330ml".
final _alone = RegExp(
  r'(?<![\p{L}\d/:.,-])(?:\d{1,3}(?:[.,]\d{3})+(?:[.,]\d{1,2})?|'
  r'\d+[.,]\d{1,2}|\d{1,6})(?![\p{L}\d/:%]|[.,]\d)',
  unicode: true,
);

/// What a table puts between its numbers and the name.
final _filler = RegExp(
  '(?<=\\s)(?:${_currencies.keys.join('|')}|LE|€|\\\$|ج\\.?م|[x×*.:=-]+)(?=\\s|\$)',
);

/// The dish of a [line] with a quantity, a price of one and a total, in
/// whatever order: Arabic turns a printed table round. They are known by
/// quantity × price = total. A receipt may cut the price of one ("12.1" is
/// 12.16), so it may be off by one step of its last digit. Null when no order
/// fits.
SplitDish? _tableDish(String line, int decimals) {
  final found = _alone.allMatches(line).toList();
  if (found.length != 3) return null;
  final values = [for (final m in found) _number(m[0]!, decimals)];
  final cents = RegExp(decimals == 3 ? r'[.,](\d{1,3})$' : r'[.,](\d{1,2})$');
  bool whole(int i) => !cents.hasMatch(found[i][0]!);
  ({int count, int total})? best;
  for (var c = 0; c < 3; c++) {
    final count = values[c];
    if (count < 1 || count > 99 || count != count.truncate()) continue;
    for (final (one, total) in [
      ((c + 1) % 3, (c + 2) % 3),
      ((c + 2) % 3, (c + 1) % 3),
    ]) {
      final cut = cents.firstMatch(found[one][0]!)?[1];
      final step = cut == null ? 0 : 1 / pow(10, cut.length);
      if (values[one] <= 0 ||
          values[total] < values[one] ||
          (count * values[one] - values[total]).abs() > count * step + .0001) {
        continue;
      }
      // "5 1.00 5.00" is five of 1.00: a quantity has no cents, if one hasn't.
      if (best == null ||
          (whole(c) && !whole(best.count)) ||
          (whole(c) == whole(best.count) && count < values[best.count])) {
        best = (count: c, total: total);
      }
    }
  }
  if (best == null) return null;
  final name = line
      .replaceAll(_alone, ' ')
      .replaceAll(_filler, ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  return name.contains(_letters)
      ? SplitDish(
          name: name,
          price: (values[best.total] * pow(10, decimals)).round(),
          quantity: values[best.count].toInt(),
        )
      : null;
}

SplitDish? _dish(String text, int decimals) {
  // Its letters stay as they are written: the name is shown and shared.
  final line = _tidy(_digits(text));
  if (_seating.hasMatch(_plain(line)) && !line.contains(RegExp(r'\d[.,]\d'))) {
    return null;
  }
  final price = _price.firstMatch(line);
  if (price == null) return null;
  // What stands before the price: "2 Latte 70.00", "Latte 2 x 70.00".
  var name = line.substring(0, price.start);
  var quantity = 1;
  final each = RegExp(r'(\d{1,2})\s*[x×*]\s*[\d.,]+\s*$').firstMatch(name);
  // "Latte 2 35.00": the price of one stands between.
  if (each == null) {
    name = name.replaceFirst(RegExp(r'\s\d+[.,]\d+\s*$'), ' ');
  }
  final counts = [
    ?each,
    ?RegExp(r'^\s*(\d{1,2})\s*[x×*]?\s+').firstMatch(name),
    ?RegExp(r'\s[x×*]?\s*(\d{1,2})\s*[x×*]?\s*$').firstMatch(name),
  ];
  if (counts.firstOrNull case final count? when int.parse(count[1]!) > 0) {
    quantity = int.parse(count[1]!);
    name = name.replaceRange(count.start, count.end, ' ');
  }
  // The price of one, a currency and dots that lead to the price.
  name = name
      .replaceAll(RegExp(r'(?:\s[\d.,]+)+\s*$'), ' ')
      .replaceAll(RegExp(r'(?:\s(?:EGP|LE|€|\$)|[\s.:=-])+$'), '')
      .trim();
  final amount = (_number(price[1]!, decimals) * pow(10, decimals)).round();
  return name.contains(_letters) && amount > 0
      ? SplitDish(name: name, price: amount, quantity: quantity)
      : null;
}

/// What a size is measured in: "Coke 330 ml" has no quantity in it.
final _size = RegExp(
  r'^\s?(?:ml|cl|l|g|gm|gr|kg|مل|لتر|جم|جرام|كجم)(?![\p{L}\d])',
  caseSensitive: false,
  unicode: true,
);

/// "100234 Milk 30.00": no price of a currency with cents is that long.
final _itemCode = RegExp(r'^\d{5,}$');

/// The numbers of a receipt's line, and where they stand around its name. The
/// lines of a receipt that are printed the same way have the same [shape].
final class ReceiptLine {
  ReceiptLine._(this.name, this.numbers, this.shape, this._decimals);

  factory ReceiptLine.of(String text, int decimals) {
    final line = _tidy(_digits(text));
    final found = [
      for (final m in _alone.allMatches(line))
        if (!_size.hasMatch(line.substring(m.end)) &&
            !(decimals > 0 && _itemCode.hasMatch(m[0]!)))
          m,
    ];
    // As long as the line, so the name stands where it stood.
    var name = line;
    for (final m in found) {
      name = name.replaceRange(m.start, m.end, ' ' * (m.end - m.start));
    }
    name = name.replaceAllMapped(_filler, (m) => ' ' * m[0]!.length);
    final start = name.indexOf(_letters);
    return ReceiptLine._(
      name.replaceAll(RegExp(r'\s+'), ' ').trim(),
      [for (final m in found) m[0]!],
      [for (final m in found) m.start < start ? '<' : '>'].join(),
      decimals,
    );
  }

  final String name;

  /// As printed, in Western digits.
  final List<String> numbers;

  /// `<` for each number before the name and `>` for each after it.
  final String shape;
  final int _decimals;

  double _value(int i) => _number(numbers[i], _decimals);

  bool _hasCents(int i) => numbers[i].contains(RegExp('[.,]'));

  /// The step of a number's last printed digit: a receipt may cut the price of
  /// one there.
  double _step(int i) {
    final cut = RegExp(r'[.,](\d{1,3})$').firstMatch(numbers[i])?[1];
    return cut == null ? 0 : 1 / pow(10, cut.length);
  }

  bool _isQuantity(int i) {
    final value = _value(i);
    return value >= 1 && value <= 99 && value == value.truncate();
  }

  /// Whether nothing says which number is the total. With three or more: no two
  /// of the others make the last one. With two: the last is the smaller and
  /// can't be the price.
  bool get _isUnclear {
    if (!name.contains(_letters) || numbers.length < 2) return false;
    final last = numbers.length - 1, total = _value(last);
    if (numbers.length > 2) {
      for (var count = 0; count < last; count++) {
        if (!_isQuantity(count)) continue;
        for (var one = 0; one < last; one++) {
          if (one != count &&
              (_value(count) * _value(one) - total).abs() <=
                  _value(count) * _step(one) + .0001) {
            return false;
          }
        }
      }
      return true;
    }
    return total < _value(0) && (_hasCents(0) || !_hasCents(last));
  }

  /// The dish that [answer] makes of this, null when it can't be right: the
  /// quantity is whole, and one costs no more than the line does.
  SplitDish? _dishFrom(LineAnswer answer) {
    final total = _value(answer.total);
    final quantity = answer.quantity;
    if (total <= 0 || quantity != null && !_isQuantity(quantity)) return null;
    // With more numbers than these three, one can be the shop's own code.
    final others = [
      for (var i = 0; i < numbers.length; i++)
        if (i != quantity && i != answer.total) _value(i) <= total,
    ];
    if (numbers.length > 3 ? !others.contains(true) : others.contains(false)) {
      return null;
    }
    return SplitDish(
      name: name,
      price: (total * pow(10, _decimals)).round(),
      quantity: quantity == null ? 1 : _value(quantity).toInt(),
    );
  }
}

/// What the user said about the numbers of one [ReceiptLine]: it holds for
/// every line of the same [shape] (ADR 0065).
final class LineAnswer {
  const LineAnswer({required this.shape, required this.total, this.quantity});

  final String shape;

  /// Which of the numbers is the total.
  final int total;

  /// Which is the quantity; null when the other one is the price of one.
  final int? quantity;
}

/// The dish of a line of a receipt that says [paid] (0 for nothing), with the
/// line itself when that is unclear.
SplitDish? _receiptDish(String text, int decimals, int paid) {
  final line = _tidy(_digits(text));
  if (_tableDish(line, decimals) case final dish?) return dish;
  final guess = _dish(text, decimals);
  final read = ReceiptLine.of(text, decimals);
  if (guess != null && !read._isUnclear) return guess;
  final count = read.numbers.length;
  int minor(int i) => (read._value(i) * pow(10, decimals)).round();
  if (guess != null) {
    return SplitDish(
      name: read.name,
      price: guess.price,
      // "40 Kofta 12 2" is not forty of them for 2.
      quantity: guess.quantity * pow(10, decimals) <= guess.price
          ? guess.quantity
          : 1,
      line: text.trim(),
    );
  }
  // Without a price at its end, every number is before the name. It is an item
  // only when they look like prices.
  if (count < 2 ||
      count == 2 && !read._hasCents(0) && !read._hasCents(1) ||
      !read.name.contains(_letters) ||
      _seating.hasMatch(_plain(line))) {
    return null;
  }
  if (!read._isUnclear) {
    if (minor(count - 1) == 0) return null;
    return SplitDish(
      name: read.name,
      price: minor(count - 1),
      quantity: count == 2 && !read._hasCents(0) && read._isQuantity(0)
          ? read._value(0).toInt()
          : 1,
    );
  }
  // A price has cents where any number of its line has them.
  final cents = read.numbers.indexed.any((n) => read._hasCents(n.$1));
  final prices = [
    for (var i = 0; i < count; i++)
      if ((read._hasCents(i) || !cents) && (paid == 0 || minor(i) <= paid))
        minor(i),
  ];
  return prices.isEmpty
      ? null
      : SplitDish(
          name: read.name,
          price: prices.reduce(max),
          line: text.trim(),
        );
}

/// What [dish] is after [answer]: unchanged when that is about other lines,
/// and marked when it doesn't fit this one. Never a guess.
SplitDish answeredDish(
  BillSplit bill,
  SplitDish dish,
  LineAnswer answer, {
  String? layout,
}) {
  if (dish.line == null) return dish;
  final read = ReceiptLine.of(dish.line!, Money.decimalsOf(bill.currency));
  if (read.shape != answer.shape) return dish;
  final fits = read._dishFrom(answer);
  return fits == null || bill.printed > 0 && fits.price > bill.printed
      ? dish.toCheck()
      : dish.settledAs(
          name: fits.name,
          price: fits.price,
          quantity: fits.quantity,
          layout: layout,
        );
}

/// [bill] after [answer], still coming to the receipt's total. [rest] is the
/// name of what the dishes don't explain, as in [formSplit], and [layout] the
/// saved answer it came from when the user wasn't asked.
BillSplit withAnswer(
  BillSplit bill,
  LineAnswer answer, {
  String rest = '',
  String? layout,
}) {
  final dishes = [
    for (final d in bill.dishes) answeredDish(bill, d, answer, layout: layout),
  ];
  if (bill.printed == 0) return bill.copyWith(dishes: dishes);
  final at = dishes.indexWhere((d) => d.isRest);
  final old = at < 0 ? null : dishes.removeAt(at);
  return _comingTo(
    bill.copyWith(
      paidInFull: false,
      taxBp: BillSplit.defaultTaxBp(bill.currency),
      serviceBp: BillSplit.defaultServiceBp(bill.currency),
      rounding: 0,
      discount: 0,
    ),
    dishes,
    bill.printed,
    old ?? SplitDish(name: rest, price: 0, isRest: true),
  );
}

/// [bill] with [dishes], coming to [paid]: with the usual tax and service where
/// that is what was charged, up to 1% of [paid] off, which is shown as
/// rounding. Else what they don't explain is [rest].
BillSplit _comingTo(
  BillSplit bill,
  List<SplitDish> dishes,
  int paid,
  SplitDish rest,
) {
  final sum = dishes.fold<int>(0, (sum, d) => sum + d.price);
  final usual = bill.copyWith(dishes: dishes);
  final onTop = usual.shares.total.minorUnits - sum;
  final gap = paid - sum - onTop;
  if (sum != paid && onTop > 0 && gap.abs() * 100 <= paid) {
    return usual.copyWith(rounding: gap);
  }
  return bill.copyWith(
    paidInFull: true,
    taxBp: 0,
    serviceBp: 0,
    dishes: [
      ...dishes,
      if (sum < paid) rest.copyWith(price: paid - sum),
    ],
    discount: sum > paid ? sum - paid : 0,
  );
}

/// [bill] of a form that says [paid], 0 when it says nothing. It is one dish,
/// [name], with nothing on top (ADR 0034).
///
/// A receipt's form also gives [rest]: the items in its Description are the
/// dishes then, and they come to [paid] as [_comingTo] says. [rest] can be a
/// dish the receipt's reading missed. Lines whose numbers can't be told apart
/// are left [BillSplit.unclear], unless the whole receipt adds up as read.
BillSplit formSplit(
  BillSplit bill,
  int paid, {
  required String name,
  String? rest,
}) {
  final decimals = Money.decimalsOf(bill.currency);
  final dishes = [
    if (rest != null)
      for (final line in bill.description.split('\n'))
        ?_receiptDish(line, decimals, paid),
  ];
  if (paid == 0) return bill.copyWith(dishes: dishes);
  final split = _comingTo(
    bill.copyWith(printed: rest == null ? 0 : paid),
    dishes,
    paid,
    dishes.isEmpty
        ? SplitDish(name: name, price: 0)
        : SplitDish(name: rest!, price: 0, isRest: true),
  );
  final addsUp =
      split.rounding == 0 &&
      split.discount == 0 &&
      split.dishes.length == dishes.length;
  if (!addsUp) return split;
  return split.copyWith(
    dishes: [
      for (final d in split.dishes)
        d.settledAs(name: d.name, price: d.price, quantity: d.quantity),
    ],
  );
}
