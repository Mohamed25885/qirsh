import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/format_money.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/features/entries/log_expense_screen.dart';
import 'package:qirsh/features/home/home_screen.dart';
import 'package:qirsh/features/onboarding/onboarding_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

void main() {
  for (final textScale in [1.0, 1.3]) {
    testWidgets('a first launch in Arabic is right-to-left on every screen '
        'without overflow (text scale $textScale)', (tester) async {
      final c = makeContainer();
      await pumpQirsh(tester, c, textScale: textScale);

      // Onboarding: picking Arabic switches the app to it at once.
      await tester.tap(find.text('العربية'));
      await settle(tester);
      expectRtl(tester, OnboardingScreen);

      // Opening the currency list and closing it picks nothing: Start stays
      // off until the user taps a currency.
      await tester.tap(find.byKey(const Key('defaultCurrency')));
      await settle(tester);
      Navigator.of(tester.element(find.byType(BottomSheet))).pop();
      await settle(tester);
      expect(find.text('AFN'), findsNothing);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );

      await tester.tap(find.byKey(const Key('defaultCurrency')));
      await settle(tester);
      await tester.enterText(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(TextField),
        ),
        'EGP',
      );
      await settle(tester);
      await tester.tap(find.widgetWithText(ListTile, 'EGP'));
      await settle(tester);
      await tester.tap(find.text('ابدأ'));
      await settle(tester);

      expectRtl(tester, HomeScreen);
      expect(find.text('محفظة نقدية'), findsOneWidget);
      final settings = await tester.runAsync(
        () => latest(c, settingsProvider.future),
      );
      expect(settings?.defaultCurrency, 'EGP');
      // The language is kept on this phone, not in the synced settings.
      final phone = await tester.runAsync(SharedPreferences.getInstance);
      expect(phone!.getString('locale'), 'ar');

      // Log an Expense, hitting the amount check and the date picker on the way.
      await tester.tap(find.byType(FloatingActionButton));
      await settle(tester);
      expectRtl(tester, LogExpenseScreen);
      // Western digits everywhere, dates included (docs/design/theme.md).
      final paidDate = tester.widget<ListTile>(
        find.widgetWithText(ListTile, 'تاريخ الدفع'),
      );
      final dateText = (paidDate.subtitle! as Text).data!;
      expect(dateText, contains('12'));
      expect(dateText, isNot(matches('[٠-٩]')));
      await tester.tap(find.text('حفظ'));
      await settle(tester);
      expect(find.text('أدخل مبلغًا أكبر من صفر'), findsOneWidget);

      await tester.tap(find.text('تاريخ الدفع'));
      await settle(tester);
      expect(find.byType(DatePickerDialog), findsOneWidget);
      Navigator.of(tester.element(find.byType(DatePickerDialog))).pop();
      await settle(tester);

      await tester.enterText(find.byType(TextFormField), '12.5');
      await tester.tap(find.text('حفظ'));
      await settle(tester);

      expectRtl(tester, HomeScreen);
      expect(find.text(formatMoney(Money(-1250, 'EGP'), 'ar')), findsOneWidget);
    });
  }

  testWidgets('the language stays on the phone across restarts, and the '
      'synced settings have no language', (tester) async {
    final c = makeContainer();
    await tester.runAsync(
      () => c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP'),
    );

    await pumpQirsh(tester, c, phoneStorage: {'locale': 'ar'});

    expectRtl(tester, HomeScreen);
    final db = c.read(databaseProvider);
    expect(
      db.appSettings.$columns.map((col) => col.name),
      isNot(contains('language')),
    );
  });

  testWidgets('the data-error screen shows a translated message, '
      'right-to-left, without overflow (text scale 1.3)', (tester) async {
    final c = makeContainer(
      overrides: [
        settingsProvider.overrideWith(
          (ref) => Stream.error(StateError('database key missing')),
        ),
      ],
    );
    await pumpQirsh(tester, c, textScale: 1.3, phoneStorage: {'locale': 'ar'});

    final message = find.text(
      'تعذّر على قرش فتح بياناتك. أعد تشغيل التطبيق، وإذا تكرر ذلك فاستعد نسخة احتياطية.',
    );
    expect(message, findsOneWidget);
    expect(Directionality.of(tester.element(message)), TextDirection.rtl);
    expect(find.textContaining('database key missing'), findsNothing);
  });
}
