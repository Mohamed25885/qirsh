import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/core/money_input_formatter.dart';
import 'package:qirsh/domain/number_marks.dart';

TextEditingValue at(String text, [int? cursor]) => TextEditingValue(
  text: text,
  selection: TextSelection.collapsed(offset: cursor ?? text.length),
);

void main() {
  const dotMarks = NumberMarks.dot;
  const standard = MoneyInputFormatter(NumberMarks.standard);
  const dot = MoneyInputFormatter(NumberMarks.dot);

  /// Types [typed] into [before] with the cursor at [cursor] and returns the
  /// text with a | where the cursor ends up.
  String type(MoneyInputFormatter f, String before, int cursor, String typed) {
    final after =
        before.substring(0, cursor) + typed + before.substring(cursor);
    final v = f.formatEditUpdate(
      at(before, cursor),
      at(after, cursor + typed.length),
    );
    return '${v.text.substring(0, v.selection.baseOffset)}|'
        '${v.text.substring(v.selection.baseOffset)}';
  }

  test('typing 1000 shows 1,000 as you type', () {
    var text = '';
    for (final d in '1000'.split('')) {
      final v = standard.formatEditUpdate(at(text), at('$text$d'));
      text = v.text;
    }
    expect(text, '1,000');
  });

  test('the cursor stays where it was relative to the digits', () {
    expect(type(standard, '999', 3, '9'), '9,999|');
    expect(type(standard, '1,234', 3, '9'), '12,9|34');
    expect(type(standard, '1,234', 0, '5'), '5|1,234');
    expect(type(standard, '12,345', 2, '0'), '120|,345');
  });

  test('the decimal part is never grouped and takes one mark only', () {
    expect(type(standard, '1234.5678', 9, '9'), '1,234.56789|');
    expect(type(standard, '1,234.5', 7, '.'), '1,234.5|');
    expect(type(standard, '', 0, '.5'), '.5|');
  });

  test('a typed group mark is ignored, a typed decimal mark is kept', () {
    expect(type(standard, '100', 3, ','), '100|');
    expect(type(standard, '100', 3, '.'), '100.|');
  });

  test('Arabic-Indic digits stay Arabic-Indic, with Arabic marks', () {
    expect(type(standard, '١٢٣', 3, '٤'), '١٬٢٣٤|');
    expect(type(standard, '١٬٢٣٤', 5, '٫'), '١٬٢٣٤٫|');
    expect(type(standard, '١٬٢٣٤٫٥', 7, '٦'), '١٬٢٣٤٫٥٦|');
    expect(type(standard, '', 0, '١٢٣٤٥'), '١٢٬٣٤٥|');
  });

  test('under dot the marks are swapped, and ٫ ٬ work all the same', () {
    expect(type(dot, '123', 3, '4'), '1.234|');
    expect(type(dot, '1.234', 5, ','), '1.234,|');
    expect(type(dot, '1.234,5', 7, '.'), '1.234,5|');
    expect(type(dot, '١٢٣', 3, '٤'), '١٬٢٣٤|');
    expect(type(dot, '1.234', 5, '٫'), '1.234,|');
  });

  test('backspace over a group mark takes the digit before it', () {
    final v = standard.formatEditUpdate(at('1,000', 2), at('1000', 1));
    expect((v.text, v.selection.baseOffset), ('000', 0));
  });

  test('forward Delete over a group mark takes the digit after it', () {
    final v = standard.formatEditUpdate(at('1,000', 1), at('1000', 1));
    expect((v.text, v.selection.baseOffset), ('100', 1));
  });

  test('pasting across conventions reads the last mark as the decimal', () {
    expect(type(standard, '', 0, '1,234.56'), '1,234.56|');
    expect(type(dot, '', 0, '1,234.56'), '1.234,56|');
    expect(type(standard, '', 0, '1.234,56'), '1,234.56|');
    expect(type(dot, '', 0, '1.234,56'), '1.234,56|');
    // A 3-decimal currency: the cents are not grouped or lost.
    expect(type(standard, '', 0, '1,234.567'), '1,234.567|');
    expect(type(standard, '', 0, '1.234,567'), '1,234.567|');
    expect(type(dot, '', 0, '1,234.567'), '1.234,567|');
    expect(type(standard, '', 0, '١٬٢٣٤٫٥٦'), '١٬٢٣٤٫٥٦|');
  });

  test('a mark repeated in a paste groups; one mark alone keeps its rule', () {
    expect(type(standard, '', 0, '1.234.567'), '1,234,567|');
    expect(type(dot, '', 0, '1,234,567'), '1.234.567|');
    expect(type(standard, '', 0, '1,234'), '1,234|');
    expect(type(standard, '', 0, '12.5'), '12.5|');
    expect(type(dot, '', 0, '12,5'), '12,5|');
  });

  test('anything that is not a number is left as it was typed', () {
    expect(type(standard, '12', 2, 'a'), '12a|');
    final v = standard.formatEditUpdate(at(''), at('abc'));
    expect(v.text, 'abc');
  });

  test('a selection keeps both ends', () {
    final v = standard.formatEditUpdate(
      at('1,234'),
      const TextEditingValue(
        text: '12345',
        selection: TextSelection(baseOffset: 1, extentOffset: 4),
      ),
    );
    expect(v.text, '12,345');
    expect((v.selection.start, v.selection.end), (1, 5));
  });

  test('the style comes from the setting and the currency', () {
    TextEditingValue typeIn(String currency, NumberMarks setting) =>
        MoneyInputFormatter.of(
          setting,
          currency,
        ).formatEditUpdate(at(''), at('1234567.5'));
    expect(typeIn('EGP', NumberMarks.standard).text, '1,234,567.5');
    expect(typeIn('EUR', NumberMarks.standard).text, '12.345.675');
    expect(typeIn('EUR', NumberMarks.comma).text, '1,234,567.5');
    expect(typeIn('EGP', NumberMarks.dot).text, '12.345.675');
  });

  test('restyle keeps the typed value and writes it in the new style', () {
    const comma = NumberMarks.standard;
    String re(String t, NumberMarks from, NumberMarks to) =>
        MoneyInputFormatter.restyle(t, from, to);
    expect(re('1,234.50', comma, dotMarks), '1.234,50');
    expect(re('1.234,50', dotMarks, comma), '1,234.50');
    expect(re('1,234', comma, dotMarks), '1.234');
    expect(re('1,234.', comma, dotMarks), '1.234,');
    expect(re('١٬٢٣٤٫٥', comma, dotMarks), '١٬٢٣٤٫٥');
    expect(re('', comma, dotMarks), '');
    expect(re('abc', comma, dotMarks), 'abc');
  });
}
