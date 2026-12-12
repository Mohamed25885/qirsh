import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:qirsh/core/digits.dart';
import 'package:qirsh/core/format_day.dart';
import 'package:qirsh/core/format_money.dart';
import 'package:qirsh/domain/money.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() => initializeDateFormatting('ar'));

  test('money parts can show Arabic-Indic digits and separators', () {
    final p = moneyParts(Money(123450, 'EGP'), 'ar', arabicIndicDigits: true);
    expect('${p.whole}${p.fraction}', '١٬٢٣٤٫٥٠');
  });

  test('dates show Western digits by default, Arabic-Indic on request', () {
    final day = DateTime(2026, 12, 12);
    expect(formatDay(day, 'ar'), contains('12'));
    expect(formatDay(day, 'ar', arabicIndicDigits: true), contains('١٢'));
  });

  group('the digits preference', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('is Western until changed', () async {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      expect(await c.read(arabicIndicDigitsProvider.future), isFalse);
    });

    test('is kept on this phone (a Device preference)', () async {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      await c.read(arabicIndicDigitsProvider.notifier).set(true);
      expect(c.read(arabicIndicDigitsProvider).value, isTrue);

      final phone = await SharedPreferences.getInstance();
      expect(phone.getBool('arabicIndicDigits'), isTrue);

      final restarted = ProviderContainer();
      addTearDown(restarted.dispose);
      expect(await restarted.read(arabicIndicDigitsProvider.future), isTrue);
    });
  });
}
