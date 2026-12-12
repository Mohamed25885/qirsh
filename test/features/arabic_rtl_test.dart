import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/app.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/features/entries/log_expense_screen.dart';
import 'package:qirsh/features/home/home_screen.dart';
import 'package:qirsh/features/onboarding/onboarding_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';

// Overflow on any screen is reported as a Flutter error, which fails the test.
void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  testWidgets('every screen renders right-to-left in Arabic on a small phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    // Translations load from assets with real I/O, outside the fake clock.
    Future<void> settle() async {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
    }

    void expectRtl(Type screen) {
      expect(find.byType(screen), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.byType(screen))),
        TextDirection.rtl,
      );
    }

    final c = makeContainer();
    await tester.pumpWidget(
      UncontrolledProviderScope(container: c, child: const QirshApp()),
    );
    await settle();

    // Picking Arabic on first launch switches the app to it at once.
    await tester.tap(find.text('العربية'));
    await settle();
    expectRtl(OnboardingScreen);
    expect(find.text('العملة الافتراضية'), findsWidgets);

    await tester.runAsync(
      () => c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP', language: 'ar'),
    );
    await settle();
    expectRtl(HomeScreen);
    expect(find.text('محفظة نقدية'), findsOneWidget);

    await tester.tap(find.byType(FloatingActionButton));
    await settle();
    expectRtl(LogExpenseScreen);
    expect(find.text('المبلغ'), findsOneWidget);
    expect(find.text('طعام'), findsOneWidget);
  });
}
