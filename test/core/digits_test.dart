import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:qirsh/core/digits.dart';
import 'package:qirsh/core/format_day.dart';
import 'package:qirsh/core/format_money.dart';
import 'package:qirsh/domain/money.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() => initializeDateFormatting('ar'));

  test('westernDigits and parseWholeNumber read Arabic-Indic digits', () {
    expect(westernDigits(' ٢٥ '), '25');
    expect(parseWholeNumber('١٢'), 12);
    expect(parseWholeNumber('x'), isNull);
  });

  test('numbers convert to Arabic-Indic digits and separators', () {
    final p = moneyParts(Money(123450, 'EGP'), 'ar');
    expect(toArabicIndic('${p.whole}${p.fraction}'), '١٬٢٣٤٫٥٠');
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

  group('digits() on a WidgetRef', () {
    Future<String> shown(WidgetTester tester, bool arabicIndic) async {
      SharedPreferences.setMockInitialValues({
        'arabicIndicDigits': arabicIndic,
      });
      late String out;
      await tester.pumpWidget(
        ProviderScope(
          child: Consumer(
            builder: (context, ref, _) {
              out = ref.digits('12.50');
              return const SizedBox();
            },
          ),
        ),
      );
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
      return out;
    }

    testWidgets('leaves Western digits alone', (tester) async {
      expect(await shown(tester, false), '12.50');
    });

    testWidgets('converts to Arabic-Indic when the phone is set to', (
      tester,
    ) async {
      expect(await shown(tester, true), '١٢٫٥٠');
    });
  });
}
