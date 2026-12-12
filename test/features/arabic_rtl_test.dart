import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/app.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/features/entries/log_expense_screen.dart';
import 'package:qirsh/features/home/home_screen.dart';
import 'package:qirsh/features/onboarding/onboarding_screen.dart';

import '../helpers.dart';

// Overflow on any screen is reported as a Flutter error, which fails the test.
void main() {
  testWidgets('every screen renders right-to-left in Arabic on a small phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.localesTestValue = const [Locale('ar')];
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);

    final c = makeContainer();
    await tester.pumpWidget(
      UncontrolledProviderScope(container: c, child: const QirshApp()),
    );
    await tester.pumpAndSettle();

    void expectRtl(Type screen) {
      expect(find.byType(screen), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.byType(screen))),
        TextDirection.rtl,
      );
    }

    expectRtl(OnboardingScreen);
    expect(find.text('العملة الافتراضية'), findsWidgets);

    await tester.runAsync(
      () => c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP', language: 'ar'),
    );
    await tester.pumpAndSettle();
    expectRtl(HomeScreen);
    expect(find.text('محفظة نقدية'), findsOneWidget);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expectRtl(LogExpenseScreen);
    expect(find.text('المبلغ'), findsOneWidget);
  });
}
