import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/widgets/money_text.dart';
import 'package:qirsh/core/widgets/rows.dart';
import 'package:qirsh/core/widgets/widgets.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/features/entries/add_entry_screen.dart';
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
      // On a small phone at 1.3 the second card is below the fold.
      await tester.ensureVisible(find.text('العربية'));
      await tester.tap(find.text('العربية'));
      await settle(tester);
      expectRtl(tester, OnboardingScreen);
      expect(find.byType(SectionCaption), findsWidgets);

      // Continue to the currency step. Opening the currency list and closing
      // it picks nothing: the chosen currency stays.
      await tester.tap(find.text('متابعة'));
      await settle(tester);
      expectRtl(tester, OnboardingScreen);
      await tester.tap(find.byKey(const Key('defaultCurrency')));
      await settle(tester);
      Navigator.of(tester.element(find.byType(BottomSheet))).pop();
      await settle(tester);
      expect(find.text('AFN'), findsNothing);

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
      await tester.tap(find.byKey(const Key('currency.EGP')));
      await settle(tester);
      await tester.tap(find.text('متابعة'));
      await settle(tester);
      // App Lock is only suggested; "Not now" finishes.
      expect(find.widgetWithText(FilledButton, 'تعيين رمز'), findsOneWidget);
      await tester.tap(find.text('ليس الآن'));
      await settle(tester);

      expectRtl(tester, HomeScreen);
      // The hero is this month's spending; the wallet is its Cash chip.
      expect(find.text('أنفقت هذا الشهر'), findsOneWidget);
      expect(find.byType(QuickEntryBar), findsOneWidget);
      expect(find.byType(AccountChip), findsOneWidget);
      expect(find.text('نقد'), findsOneWidget);
      expect(
        tester.widget<MoneyText>(find.byType(MoneyText).first).hero,
        isTrue,
      );
      final settings = await tester.runAsync(
        () => latest(c, settingsProvider.future),
      );
      expect(settings?.defaultCurrency, 'EGP');
      // The language is kept on this phone, not in the synced settings.
      final phone = await tester.runAsync(SharedPreferences.getInstance);
      expect(phone!.getString('locale'), 'ar');

      // Log an Expense, hitting the amount check and the date picker on the way.
      await openAddExpense(tester);
      expectRtl(tester, AddEntryScreen);
      expect(find.byType(CategoryGrid), findsOneWidget);
      // The amount comes first; the details are further down.
      await tester.scrollUntilVisible(
        find.byKey(const Key('paidDate')),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byType(InsetGroupedRows), findsOneWidget);
      // Western digits everywhere, dates included (docs/design/theme.md).
      final paidDate = tester.widget<NavRow>(
        find.widgetWithText(NavRow, 'تاريخ الدفع والوقت المحلي'),
      );
      final dateText = tester
          .widgetList<Text>(
            find.descendant(
              of: find.byWidget(paidDate),
              matching: find.byType(Text),
            ),
          )
          .map((t) => t.data ?? '')
          .join(' ');
      expect(dateText, contains('12'));
      expect(dateText, isNot(matches('[٠-٩]')));
      await tester.tap(find.text('حفظ'));
      await settle(tester);
      // Form errors are the theme's amber, never Material red.
      final error = tester.widget<Text>(find.text('أدخل مبلغًا أكبر من صفر'));
      expect(error.style!.color, const Color(0xFF8F5F00)); // light theme

      await tester.tap(find.byKey(const Key('paidDate')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('pickDay')));
      await settle(tester);
      expect(find.byType(DatePickerDialog), findsOneWidget);
      // The picker shows Western digits too.
      final pickerText = tester
          .widgetList<Text>(
            find.descendant(
              of: find.byType(DatePickerDialog),
              matching: find.byType(Text),
            ),
          )
          .map((t) => t.data ?? '')
          .join(' ');
      expect(pickerText, contains('12'));
      expect(pickerText, isNot(matches('[٠-٩]')));
      Navigator.of(tester.element(find.byType(DatePickerDialog))).pop();
      await settle(tester);
      await tester.tap(find.text('تم'));
      await settle(tester);

      await tester.enterText(find.byKey(const Key('amount')), '12.5');

      await tester.enterText(find.byKey(const Key('title')), 'Test');
      await tester.tap(find.text('حفظ'));
      await settle(tester);

      expectRtl(tester, HomeScreen);
      // The wallet's chip: words, not a minus sign, and the code stays
      // before the number. (The hero above it is what was spent.)
      final balance = tester
          .widget<RichText>(
            find
                .descendant(
                  of: find.byType(AccountChip),
                  matching: find.textContaining(
                    'EGP 12.50',
                    findRichText: true,
                  ),
                )
                .first,
          )
          .text
          .toPlainText();
      expect(balance, isNot(contains('-')));
      expect(balance, contains('تحت الصفر'));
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
