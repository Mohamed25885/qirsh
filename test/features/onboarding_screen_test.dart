import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/digits.dart';
import 'package:qirsh/core/widgets/big_money.dart';
import 'package:qirsh/core/widgets/pill_button.dart';
import 'package:qirsh/core/widgets/radio_option.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/data/settings_repository.dart';
import 'package:qirsh/domain/account.dart';
import 'package:qirsh/features/home/home_screen.dart';
import 'package:qirsh/features/onboarding/onboarding_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

/// The real repository, counting how often onboarding is finished.
class _CountingSettings extends SettingsRepository {
  _CountingSettings(super.db, super.hlc, super.accounts);
  int calls = 0;

  @override
  Future<void> completeOnboarding({required String defaultCurrency}) {
    calls++;
    return super.completeOnboarding(defaultCurrency: defaultCurrency);
  }
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await settle(tester);
}

bool _chipSelected(WidgetTester tester, String code) =>
    tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, code)).selected;

bool _enabled(WidgetTester tester, String label) =>
    tester
        .widget<FilledButton>(find.widgetWithText(FilledButton, label))
        .onPressed !=
    null;

void main() {
  testWidgets('step 1: picking a language applies at once and is saved on '
      'this phone', (tester) async {
    final c = makeContainer();
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    expect(find.byType(RadioOption), findsNWidgets(2));
    expect(
      find.text(
        'Your money and your trips, on your phone. '
        'Encrypted, with no account to make.',
      ),
      findsOneWidget,
    );

    await _tap(tester, find.text('العربية'));

    expectRtl(tester, OnboardingScreen);
    expect(find.text('متابعة'), findsOneWidget);
    final phone = await tester.runAsync(SharedPreferences.getInstance);
    expect(phone!.getString('locale'), 'ar');
  });

  testWidgets('forward through the three steps; step 3 offers a PIN that is '
      'not available yet', (tester) async {
    final c = makeContainer();
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});

    await _tap(tester, find.text('Continue'));
    expect(find.text('How do you count your money?'), findsOneWidget);
    await _tap(tester, find.text('Continue'));

    expect(find.text('Lock Qirsh?'), findsOneWidget);
    expect(_enabled(tester, 'Set a PIN · Coming soon'), isFalse);
    // Only the button says it; the rows are the canvas's plain ones.
    expect(find.text('Coming soon'), findsNothing);
    expect(find.text('Not now'), findsOneWidget);
    // "Not now" is the borderless ghost pill.
    expect(find.widgetWithText(TextButton, 'Not now'), findsOneWidget);
    // Nothing is saved until the user finishes.
    expect(
      await tester.runAsync(() => latest(c, settingsProvider.future)),
      isNull,
    );
  });

  testWidgets('step 2: five quick chips, EGP chosen, and a chip changes the '
      'currency', (tester) async {
    final c = makeContainer();
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    await _tap(tester, find.text('Continue'));

    for (final code in ['EGP', 'USD', 'EUR', 'SAR', 'AED']) {
      expect(find.widgetWithText(ChoiceChip, code), findsOneWidget);
    }
    expect(_chipSelected(tester, 'EGP'), isTrue);
    // No suggestion line until Location-Based Currency exists (#21).
    expect(find.textContaining('Suggested from'), findsNothing);

    await _tap(tester, find.widgetWithText(ChoiceChip, 'USD'));
    expect(_chipSelected(tester, 'USD'), isTrue);
    expect(_chipSelected(tester, 'EGP'), isFalse);
  });

  testWidgets('step 2: the full list picks any currency, and opening it '
      'without choosing changes nothing', (tester) async {
    final c = makeContainer();
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    await _tap(tester, find.text('Continue'));

    await _tap(tester, find.byKey(const Key('defaultCurrency')));
    Navigator.of(tester.element(find.byType(BottomSheet))).pop();
    await settle(tester);
    expect(_chipSelected(tester, 'EGP'), isTrue);

    await _tap(tester, find.byKey(const Key('defaultCurrency')));
    await tester.enterText(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(TextField),
      ),
      'JPY',
    );
    await settle(tester);
    await _tap(tester, find.byKey(const Key('currency.JPY')));
    expect(
      find.descendant(
        of: find.byKey(const Key('defaultCurrency')),
        matching: find.text('JPY'),
      ),
      findsOneWidget,
    );
    for (final code in ['EGP', 'USD', 'EUR', 'SAR', 'AED']) {
      expect(_chipSelected(tester, code), isFalse);
    }
  });

  testWidgets('step 2: Digits show a live preview and are saved on this '
      'phone', (tester) async {
    final c = makeContainer();
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    await _tap(tester, find.text('Continue'));
    expect(c.read(arabicIndicDigitsProvider).value, isFalse);
    String preview() => tester
        .widget<RichText>(
          find.descendant(
            of: find.byType(BigMoney),
            matching: find.byType(RichText),
          ),
        )
        .text
        .toPlainText();
    expect(preview(), contains('7,850'));

    await _tap(tester, find.textContaining('١٢٣'));

    expect(preview(), contains('٧٬٨٥٠'));
    expect(c.read(arabicIndicDigitsProvider).value, isTrue);
    final phone = await tester.runAsync(SharedPreferences.getInstance);
    expect(phone!.getBool('arabicIndicDigits'), isTrue);
  });

  testWidgets('step 2: the field reads code, name and a chevron; a currency '
      'without a name shows its code alone', (tester) async {
    final c = makeContainer();
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    await _tap(tester, find.text('Continue'));

    final field = find.byKey(const Key('defaultCurrency'));
    for (final text in ['EGP', 'Egyptian Pound']) {
      expect(
        find.descendant(of: field, matching: find.text(text)),
        findsOneWidget,
      );
    }
    expect(
      find.descendant(of: field, matching: find.byIcon(Icons.chevron_right)),
      findsOneWidget,
    );

    await _tap(tester, find.widgetWithText(ChoiceChip, 'USD'));
    expect(
      find.descendant(of: field, matching: find.text('US Dollar')),
      findsOneWidget,
    );
    await _tap(tester, field);
    await tester.enterText(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(TextField),
      ),
      'XOF',
    );
    await settle(tester);
    await _tap(tester, find.byKey(const Key('currency.XOF')));
    expect(
      find.descendant(of: field, matching: find.text('XOF')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: field, matching: find.byType(Text)),
      findsOneWidget,
    );
  });

  testWidgets('step 2: the suggestion line has a globe and isolates the '
      'country', (tester) async {
    final c = makeContainer();
    await pumpInLocale(
      tester,
      const OnboardingScreen(
        suggestion: (currency: 'SAR', country: 'Saudi Arabia'),
      ),
      language: 'ar',
    );
    await _tap(tester, find.text('متابعة'));

    final line = find.textContaining('Saudi Arabia');
    expect(
      tester.widget<Text>(line).data,
      contains('\u2068Saudi Arabia\u2069'),
    );
    expect(find.byIcon(Icons.public), findsOneWidget);
    c.dispose();
  });

  testWidgets('step 2: a suggestion, once given, is chosen and named', (
    tester,
  ) async {
    final c = makeContainer();
    await pumpInLocale(
      tester,
      const OnboardingScreen(
        suggestion: (currency: 'SAR', country: 'Saudi Arabia'),
      ),
      language: 'en',
    );
    await _tap(tester, find.text('Continue'));

    expect(
      find.text('Suggested from your mobile network: \u2068Saudi Arabia\u2069'),
      findsOneWidget,
    );
    expect(_chipSelected(tester, 'SAR'), isTrue);
    c.dispose();
  });

  testWidgets('Back returns to the step before and keeps every choice', (
    tester,
  ) async {
    final c = makeContainer();
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    await _tap(tester, find.text('Continue'));
    await _tap(tester, find.widgetWithText(ChoiceChip, 'EUR'));
    await _tap(tester, find.textContaining('١٢٣'));
    await _tap(tester, find.text('Continue'));
    expect(find.text('Lock Qirsh?'), findsOneWidget);

    await _tap(tester, find.byType(BackButton));
    expect(find.text('How do you count your money?'), findsOneWidget);
    expect(_chipSelected(tester, 'EUR'), isTrue);
    expect(c.read(arabicIndicDigitsProvider).value, isTrue);

    // The phone's own back does the same; there is no Back on step 1.
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byType(RadioOption), findsNWidgets(2));
    expect(find.byType(BackButton), findsNothing);
    await _tap(tester, find.text('Continue'));
    expect(_chipSelected(tester, 'EUR'), isTrue);
  });

  testWidgets('Not now finishes: the Default Currency is saved with its Cash '
      'Wallet and Home opens', (tester) async {
    final c = makeContainer();
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    await _tap(tester, find.text('Continue'));
    await _tap(tester, find.widgetWithText(ChoiceChip, 'USD'));
    await _tap(tester, find.text('Continue'));

    await _tap(tester, find.text('Not now'));

    expect(find.byType(HomeScreen), findsOneWidget);
    final settings = await tester.runAsync(
      () => latest(c, settingsProvider.future),
    );
    expect(settings?.defaultCurrency, 'USD');
    final wallets = await tester.runAsync(
      () => latest(c, balancesProvider.future),
    );
    expect(wallets!.single.account.type, AccountType.cashWallet);
    expect(wallets.single.account.currency, 'USD');
    final phone = await tester.runAsync(SharedPreferences.getInstance);
    expect(phone!.getString('locale'), 'en');
  });

  testWidgets('tapping Not now twice finishes onboarding once', (tester) async {
    late _CountingSettings settings;
    final c = makeContainer(
      overrides: [
        settingsRepositoryProvider.overrideWith(
          (ref) => settings = _CountingSettings(
            ref.watch(databaseProvider),
            ref.watch(hlcClockProvider),
            ref.watch(accountsRepositoryProvider),
          ),
        ),
      ],
    );
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    await _tap(tester, find.text('Continue'));
    await _tap(tester, find.text('Continue'));

    // Two taps before the screen can redraw.
    await tester.tap(find.text('Not now'));
    await tester.tap(find.text('Not now'), warnIfMissed: false);
    await settle(tester);

    expect(settings.calls, 1);
  });

  for (final textScale in [1.0, 1.3]) {
    testWidgets('Arabic, right-to-left on a 320x568 phone at text scale '
        '$textScale: every step fits and works', (tester) async {
      final c = makeContainer();
      await pumpQirsh(
        tester,
        c,
        textScale: textScale,
        phoneStorage: {'locale': 'ar'},
      );
      expectRtl(tester, OnboardingScreen);
      expect(find.byType(RadioOption), findsNWidgets(2));

      await _tap(tester, find.text('متابعة'));
      expectRtl(tester, OnboardingScreen);
      await _tap(tester, find.widgetWithText(ChoiceChip, 'AED'));
      expect(_chipSelected(tester, 'AED'), isTrue);
      await tester.scrollUntilVisible(
        find.byType(BigMoney),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await _tap(tester, find.text('متابعة'));

      expect(find.text('قفل قرش؟'), findsOneWidget);
      expect(_enabled(tester, 'تعيين رمز · قريبًا'), isFalse);
      expect(find.byType(PillButton), findsNWidgets(2));
      await _tap(tester, find.byType(BackButton));
      expect(_chipSelected(tester, 'AED'), isTrue);
      await _tap(tester, find.text('متابعة'));
      await _tap(tester, find.text('ليس الآن'));
      expectRtl(tester, HomeScreen);
    });
  }
}
