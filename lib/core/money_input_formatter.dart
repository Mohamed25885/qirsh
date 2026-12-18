import 'package:flutter/services.dart';

import '../domain/number_marks.dart';

/// Groups an amount's whole part in thousands as it is typed: `1000` shows
/// `1,000` (or `1.000` under the dot Number format, ADR 0030). The cursor
/// stays between the same digits, the decimal part is never grouped, and
/// Arabic-Indic digits stay Arabic-Indic (with `٬` and `٫` for the marks).
/// Typed group marks are ignored and only the first decimal mark counts.
/// Text that is not a number is left alone, so the field's validator can say
/// so.
class MoneyInputFormatter extends TextInputFormatter {
  const MoneyInputFormatter(this.marks);

  final NumberMarks marks;

  static bool _isDigit(String c) => RegExp('[0-9٠-٩]').hasMatch(c);

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var text = newValue.text;
    var base = newValue.selection.baseOffset;
    var extent = newValue.selection.extentOffset;
    if (base < 0 || extent < 0) return newValue;

    // Backspace over a group mark would only put it back; take the digit
    // before it instead.
    final i = base;
    if (newValue.selection.isCollapsed &&
        text.length == oldValue.text.length - 1 &&
        oldValue.selection.baseOffset == i + 1 &&
        i > 0 &&
        oldValue.text.substring(0, i) + oldValue.text.substring(i + 1) ==
            text &&
        (oldValue.text[i] == marks.group || oldValue.text[i] == '٬') &&
        _isDigit(text[i - 1])) {
      text = text.substring(0, i - 1) + text.substring(i);
      base = extent = i - 1;
    }

    final whole = <String>[], fraction = <String>[];
    // Original offsets of the characters that count (digits, the decimal).
    final kept = <int>[];
    var decimal = false, arabic = false;
    for (var k = 0; k < text.length; k++) {
      final c = text[k];
      if (_isDigit(c)) {
        arabic |= c.codeUnitAt(0) >= 0x0660;
        (decimal ? fraction : whole).add(c);
        kept.add(k);
      } else if (c == marks.decimal || c == '٫') {
        if (decimal) continue;
        decimal = true;
        kept.add(k);
      } else if (c != marks.group && c != '٬' && c != ' ') {
        return newValue;
      }
    }

    final group = arabic ? '٬' : marks.group;
    final point = arabic ? '٫' : marks.decimal;
    final out = StringBuffer();
    // Offsets in [out] just after each counted character.
    final after = <int>[0];
    for (var k = 0; k < whole.length; k++) {
      if (k > 0 && (whole.length - k) % 3 == 0) out.write(group);
      out.write(whole[k]);
      after.add(out.length);
    }
    if (decimal) {
      out.write(point);
      after.add(out.length);
    }
    for (final d in fraction) {
      out.write(d);
      after.add(out.length);
    }

    int map(int offset) => after[kept.where((k) => k < offset).length];
    return TextEditingValue(
      text: out.toString(),
      selection: TextSelection(
        baseOffset: map(base),
        extentOffset: map(extent),
      ),
    );
  }
}
