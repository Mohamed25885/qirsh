import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _key = 'arabicIndicDigits';
const _western = '0123456789.,';
const _arabicIndic = '٠١٢٣٤٥٦٧٨٩٫٬';

/// [number] (digits, `.` and `,` only) with Arabic-Indic digits and
/// separators.
String toArabicIndic(String number) => number.replaceAllMapped(
  RegExp('[0-9.,]'),
  (m) => _arabicIndic[_western.indexOf(m[0]!)],
);

/// [text] with Arabic-Indic digits turned into Western ones.
String westernDigits(String text) => text.trim().replaceAllMapped(
  RegExp('[٠-٩]'),
  (m) => '${m[0]!.codeUnitAt(0) - 0x0660}',
);

/// Reads a whole number typed in Western or Arabic-Indic digits, or null.
int? parseWholeNumber(String text) => int.tryParse(westernDigits(text));

/// Whether numbers show Arabic-Indic digits instead of Western ones (the
/// default, even in Arabic). A Device preference, kept on this phone next to
/// the language (ADR 0011).
final arabicIndicDigitsProvider =
    AsyncNotifierProvider<ArabicIndicDigits, bool>(ArabicIndicDigits.new);

class ArabicIndicDigits extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async =>
      (await SharedPreferences.getInstance()).getBool(_key) ?? false;

  Future<void> set(bool on) async {
    await (await SharedPreferences.getInstance()).setBool(_key, on);
    state = AsyncData(on);
  }
}

extension DigitsRef on WidgetRef {
  /// Whether the phone is set to Arabic-Indic digits.
  bool get arabicIndic => watch(arabicIndicDigitsProvider).value ?? false;

  /// [number] in the digits the phone is set to. The one way to show a number.
  String digits(String number) => arabicIndic ? toArabicIndic(number) : number;
}
