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
  /// [marks] is the style itself (comma or dot), already resolved.
  const MoneyInputFormatter(this.marks);

  /// The formatter for a field of [currency] under the Number format
  /// [setting].
  MoneyInputFormatter.of(NumberMarks setting, String currency)
    : marks = setting.resolve(currency);

  final NumberMarks marks;

  /// [text], typed in the [from] style, written in the [to] style: what a
  /// field shows again when its currency changes. The value is kept; only the
  /// marks change. Text that is not a number comes back as it was.
  static String restyle(String text, NumberMarks from, NumberMarks to) {
    if (from == to || text.isEmpty) return text;
    final swapped = [
      for (final c in text.split(''))
        if (c == from.group || c == arabicGroupMark)
          ''
        else if (c == from.decimal || c == arabicDecimalMark)
          to.decimal
        else
          c,
    ].join();
    // The formatter groups it again in the new style (and leaves other text).
    return MoneyInputFormatter(to)
        .formatEditUpdate(
          TextEditingValue.empty,
          TextEditingValue(
            text: swapped,
            selection: TextSelection.collapsed(offset: swapped.length),
          ),
        )
        .text;
  }

  static bool _isDigit(String c) => RegExp('[0-9٠-٩]').hasMatch(c);

  static const _anyMark = ['.', ',', arabicDecimalMark, arabicGroupMark];

  /// [pasted] with its marks sorted out: its last mark is the decimal when it
  /// has two kinds, and all of them group when it has one kind repeated.
  /// Otherwise it is left for the Number format to read.
  String _readPaste(String pasted) {
    final used = {
      for (final c in pasted.split(''))
        if (_anyMark.contains(c)) c,
    };
    final count = pasted.split('').where(_anyMark.contains).length;
    if (used.length < 2 && count < 2) return pasted;
    if (used.length == 1) {
      return pasted.split('').where((c) => !_anyMark.contains(c)).join();
    }
    final last = pasted.split('').lastIndexWhere(_anyMark.contains);
    return [
      for (final (k, c) in pasted.split('').indexed)
        if (!_anyMark.contains(c)) c else if (k == last) marks.decimal,
    ].join();
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var text = newValue.text;
    var base = newValue.selection.baseOffset;
    var extent = newValue.selection.extentOffset;
    if (base < 0 || extent < 0) return newValue;

    final i = base;
    final grew = text.length - oldValue.text.length;
    if (newValue.selection.isCollapsed &&
        text.length == oldValue.text.length - 1 &&
        i < oldValue.text.length &&
        oldValue.text.substring(0, i) + oldValue.text.substring(i + 1) ==
            text &&
        (oldValue.text[i] == marks.group ||
            oldValue.text[i] == arabicGroupMark)) {
      // Deleting a group mark would only put it back: take the digit before
      // it (Backspace) or after it (Delete) instead.
      if (oldValue.selection.baseOffset == i + 1 &&
          i > 0 &&
          _isDigit(text[i - 1])) {
        text = text.substring(0, i - 1) + text.substring(i);
        base = extent = i - 1;
      } else if (oldValue.selection.baseOffset == i &&
          i < text.length &&
          _isDigit(text[i])) {
        text = text.substring(0, i) + text.substring(i + 1);
      }
    } else if (newValue.selection.isCollapsed && grew > 1 && base >= grew) {
      // A paste: when it has two kinds of mark the last one is the decimal,
      // when it has one mark repeated they group.
      final start = base - grew;
      if (oldValue.text == text.substring(0, start) + text.substring(base)) {
        final pasted = _readPaste(text.substring(start, base));
        text = text.substring(0, start) + pasted + text.substring(base);
        base = extent = start + pasted.length;
      }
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
      } else if (c == marks.decimal || c == arabicDecimalMark) {
        if (decimal) continue;
        decimal = true;
        kept.add(k);
      } else if (c != marks.group && c != arabicGroupMark && c != ' ') {
        return newValue;
      }
    }

    final group = arabic ? arabicGroupMark : marks.group;
    final point = arabic ? arabicDecimalMark : marks.decimal;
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
