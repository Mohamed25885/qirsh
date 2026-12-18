import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/widgets/qirsh_mark.dart';
import 'package:qirsh/features/onboarding/onboarding_screen.dart';
import 'package:qirsh/features/shell/main_shell.dart';
import 'package:qirsh/features/splash/splash_screen.dart';
import 'package:qirsh/data/providers.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

final _gate = NotifierProvider<_Gate, bool>(_Gate.new);

class _Gate extends Notifier<bool> {
  @override
  bool build() => false;
  void open() => state = true;
}

const _splash = Key('splash');

/// The splash's mark (Home has a small one of its own underneath).
final _splashMark = find.descendant(
  of: find.byKey(_splash),
  matching: find.byType(QirshMark),
);

QirshMarkPainter _painter(WidgetTester tester) =>
    tester
            .widget<CustomPaint>(
              find.descendant(
                of: _splashMark,
                matching: find.byType(CustomPaint),
              ),
            )
            .painter!
        as QirshMarkPainter;

Future<ProviderContainer> _start(
  WidgetTester tester, {
  bool held = false,
  bool onboarded = true,
  String language = 'en',
}) async {
  final c = makeContainer(
    splash: true,
    overrides: [if (held) appReadyProvider.overrideWith((r) => r.watch(_gate))],
  );
  if (onboarded) {
    await tester.runAsync(
      () => c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP'),
    );
  }
  // The database answers in real time: have the settings loaded by now.
  await tester.runAsync(() => latest(c, settingsProvider.future));
  await pumpQirsh(
    tester,
    c,
    textScale: 1.3,
    phoneStorage: {'locale': language},
    settleAll: false,
  );
  return c;
}

/// Moves time by [ms] in 10 ms frames, as a device does (frames never stop),
/// so a controller started by what just finished ticks at once.
Future<void> _ms(WidgetTester tester, int ms) async {
  for (var t = 0; t < ms; t += 10) {
    await tester.pump(Duration(milliseconds: ms - t < 10 ? ms - t : 10));
  }
}

void main() {
  testWidgets('it draws, finishes and hands off to Home', (tester) async {
    await _start(tester);
    expect(find.byKey(_splash), findsOneWidget);
    expect(_painter(tester).lines.first, lessThan(1));
    await _ms(tester, 1000);
    // Drawn: the whole mark and the wordmark.
    expect(_painter(tester).lines, [1, 1, 1, 1]);
    expect(_painter(tester).tail, 1);
    expect(find.text('Qirsh'), findsWidgets);
    expect(find.text('Encrypted on this phone'), findsOneWidget);
    await _ms(tester, 300);
    expect(find.byKey(_splash), findsNothing);
    expect(find.byType(MainShell), findsOneWidget);
  });

  testWidgets('first launch: the splash, then onboarding', (tester) async {
    await _start(tester, onboarded: false);
    expect(find.byKey(_splash), findsOneWidget);
    await _ms(tester, 1000);
    await _ms(tester, 300);
    expect(find.byKey(_splash), findsNothing);
    expect(find.byType(OnboardingScreen), findsOneWidget);
  });

  testWidgets('it adds no delay: gone as soon as drawn and faded', (
    tester,
  ) async {
    await _start(tester);
    await _ms(tester, 1000);
    await _ms(tester, 150);
    expect(find.byKey(_splash), findsOneWidget);
    await _ms(tester, 70);
    expect(find.byKey(_splash), findsNothing);
  });

  testWidgets('it holds on the finished frame until the app is ready', (
    tester,
  ) async {
    final c = await _start(tester, held: true);
    await _ms(tester, 5000);
    expect(find.byKey(_splash), findsOneWidget);
    expect(_painter(tester).lines, [1, 1, 1, 1]);
    c.read(_gate.notifier).open();
    await _ms(tester, 10);
    await _ms(tester, 220);
    expect(find.byKey(_splash), findsNothing);
  });

  testWidgets('it never shows on resume', (tester) async {
    await _start(tester);
    await _ms(tester, 1300);
    expect(find.byKey(_splash), findsNothing);
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
      await _ms(tester, 50);
    }
    expect(find.byKey(_splash), findsNothing);
    expect(find.byType(MainShell), findsOneWidget);
  });

  testWidgets('right to left: the lines grow from the right', (tester) async {
    await _start(tester, language: 'ar');
    await _ms(tester, 100);
    final p = _painter(tester);
    expect(p.textDirection, TextDirection.rtl);
    expect(p.lines.first, inExclusiveRange(0, 1));
    expect(find.byKey(_splash), findsOneWidget);
    await _ms(tester, 1000);
    expect(find.text('مشفّر على هذا الهاتف'), findsOneWidget);
  });

  testWidgets('left to right: the lines grow from the left', (tester) async {
    await _start(tester);
    await _ms(tester, 100);
    expect(_painter(tester).textDirection, TextDirection.ltr);
  });

  testWidgets('Reduce motion: the mark at once, the wordmark fades in over '
      '200 ms, then the 200 ms hand-off', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final c = await _start(tester, held: true);
    // The whole mark at once; the wordmark not yet.
    expect(_painter(tester).lines, [1, 1, 1, 1]);
    expect(_painter(tester).tail, 1);
    double word() => tester
        .widget<Opacity>(
          find
              .ancestor(
                of: find.text('Qirsh').last,
                matching: find.byType(Opacity),
              )
              .first,
        )
        .opacity;
    expect(word(), lessThan(0.1));
    await _ms(tester, 100);
    expect(word(), inExclusiveRange(0.1, 1));
    await _ms(tester, 150);
    expect(word(), 1);
    // Held until the app is ready, however long.
    await _ms(tester, 3000);
    expect(find.byKey(_splash), findsOneWidget);
    c.read(_gate.notifier).open();
    await _ms(tester, 150);
    expect(find.byKey(_splash), findsOneWidget);
    await _ms(tester, 100);
    expect(find.byKey(_splash), findsNothing);
  });

  testWidgets('the mark sits on the middle of the screen', (tester) async {
    await _start(tester, held: true);
    await _ms(tester, 1000);
    final box = tester.getRect(_splashMark);
    final b = QirshMarkPainter.bounds;
    final middle = box.topLeft + b.center * 1.6;
    expect(middle.dx, closeTo(160, 0.5));
    expect(box.width, 160);
  });
}
