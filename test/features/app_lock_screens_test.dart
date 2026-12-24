import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/app_lock.dart';
import 'package:qirsh/core/widgets/qirsh_mark.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/features/app_lock/app_lock_gate.dart';
import 'package:qirsh/features/app_lock/app_lock_providers.dart';
import 'package:qirsh/features/app_lock/pin_flow_screen.dart';
import 'package:qirsh/features/settings/security_screen.dart';
import 'package:qirsh/features/settings/settings_screen.dart';
import 'package:qirsh/features/shell/main_shell.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

final _lock = find.byKey(const Key('lockScreen'));

Future<ProviderContainer> _start(
  WidgetTester tester, {
  FakeAppLockStore? store,
  FakeBiometrics? biometrics,
  FakeClock? clock,
  bool onboarded = true,
  bool splash = false,
  String language = 'en',
}) async {
  final c = makeContainer(
    clock: clock,
    appLockStore: store,
    biometrics: biometrics,
    splash: splash,
  );
  if (onboarded) {
    await tester.runAsync(
      () => c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP'),
    );
  }
  await tester.runAsync(() => latest(c, settingsProvider.future));
  await pumpQirsh(
    tester,
    c,
    textScale: 1.3,
    phoneStorage: {'locale': language},
    settleAll: !splash,
  );
  return c;
}

Future<void> _type(WidgetTester tester, String pin) async {
  for (final d in pin.split('')) {
    await tester.tap(find.byKey(Key('pinKey.$d')));
    await tester.pump();
  }
  await settle(tester);
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await settle(tester);
}

/// The phone's own steps out of the app and back.
Future<void> _leave(WidgetTester tester) async {
  for (final s in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(s);
  }
  await tester.pump();
}

Future<void> _return(WidgetTester tester) async {
  for (final s in [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(s);
  }
  await settle(tester);
}

Future<void> _openSecurity(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Settings'));
  await settle(tester);
  final row = find.byKey(const Key('settingsAppLock'));
  await tester.scrollUntilVisible(
    row,
    150,
    scrollable: find.descendant(
      of: find.byType(SettingsScreen),
      matching: find.byType(Scrollable),
    ),
  );
  await _tap(tester, row);
  expect(find.byType(SecurityScreen), findsOneWidget);
}

void main() {
  // Every test leaves the app in front, as the next one expects it.
  tearDown(
    () => TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(
      AppLifecycleState.resumed,
    ),
  );

  for (final language in ['en', 'ar']) {
    testWidgets('launch asks for the PIN; the right one opens it ($language)', (
      tester,
    ) async {
      await _start(tester, store: FakeAppLockStore.on(), language: language);
      expect(_lock, findsOneWidget);
      expect(
        find.text(language == 'en' ? 'Qirsh is locked' : 'قرش مقفل'),
        findsOneWidget,
      );
      // The keypad keeps its order in Arabic too.
      expect(
        tester.getCenter(find.byKey(const Key('pinKey.1'))).dx,
        lessThan(tester.getCenter(find.byKey(const Key('pinKey.3'))).dx),
      );
      await _type(tester, '9999');
      expect(_lock, findsOneWidget);
      expect(
        find.text(
          language == 'en'
              ? 'Wrong PIN. Try again.'
              : 'رمز غير صحيح. حاول مرة أخرى.',
        ),
        findsOneWidget,
      );
      await _type(tester, '1234');
      expect(_lock, findsNothing);
      expect(find.byType(MainShell), findsOneWidget);
    });
  }

  for (final (face, words, language) in [
    (true, 'Enter your PIN or use Face ID', 'en'),
    (true, 'أدخل الرمز أو استخدم Face ID', 'ar'),
    (false, 'Enter your PIN or use your fingerprint', 'en'),
  ]) {
    testWidgets('the lock names the check the phone has: $words', (
      tester,
    ) async {
      final hash = await PlainPinHasher().hash('1234');
      await _start(
        tester,
        store: FakeAppLockStore()
          ..saved = AppLock(
            pinHash: hash,
            pinLength: 4,
            fingerprint: true,
          ).toJson(),
        biometrics: FakeBiometrics()
          ..face = face
          ..passes = false,
        language: language,
      );
      expect(find.text(words), findsOneWidget);
      expect(
        find.byIcon(face ? Icons.face : Icons.fingerprint),
        findsOneWidget,
      );
    });
  }

  testWidgets('it locks when Qirsh leaves the screen, over an open screen, '
      'and unlocking comes back to it', (tester) async {
    await _start(tester, store: FakeAppLockStore.on());
    await _type(tester, '1234');
    await _openSecurity(tester);
    await _leave(tester);
    await _return(tester);
    expect(_lock, findsOneWidget);
    // Nothing under it can be read out.
    final handle = tester.ensureSemantics();
    await tester.pump();
    expect(find.semantics.byLabel('Change PIN'), findsNothing);
    handle.dispose();
    await _type(tester, '1234');
    expect(_lock, findsNothing);
    expect(find.byType(SecurityScreen), findsOneWidget);
  });

  testWidgets('something in front of it covers it, without locking', (
    tester,
  ) async {
    await _start(tester, store: FakeAppLockStore.on());
    await _type(tester, '1234');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(find.byKey(const Key('appCover')), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.byKey(const Key('appCover')), findsNothing);
    expect(_lock, findsNothing);
  });

  testWidgets('without App Lock, leaving and coming back changes nothing', (
    tester,
  ) async {
    await _start(tester);
    await _leave(tester);
    expect(find.byKey(const Key('appCover')), findsNothing);
    await _return(tester);
    expect(_lock, findsNothing);
  });

  testWidgets("the phone's back never reaches the screens under the lock", (
    tester,
  ) async {
    await _start(tester, store: FakeAppLockStore.on());
    await _type(tester, '1234');
    await _openSecurity(tester);
    await _leave(tester);
    await _return(tester);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(_lock, findsOneWidget);
    await _type(tester, '1234');
    expect(find.byType(SecurityScreen), findsOneWidget);
  });

  testWidgets('the fingerprint is asked for at once, once each time; the key '
      'asks again', (tester) async {
    final biometrics = FakeBiometrics()..passes = false;
    await _start(
      tester,
      store: FakeAppLockStore.on(fingerprint: true),
      biometrics: biometrics,
    );
    expect(biometrics.asks, 1);
    // The dialog closing brings the app back to the front: not another ask.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settle(tester);
    expect(biometrics.asks, 1);
    expect(_lock, findsOneWidget);
    biometrics.passes = true;
    await tester.tap(find.byKey(const Key('pinKey.corner')));
    await settle(tester);
    expect(biometrics.asks, 2);
    expect(_lock, findsNothing);
    await _leave(tester);
    await _return(tester);
    expect(biometrics.asks, 3);
    expect(_lock, findsNothing);
  });

  testWidgets('too many wrong PINs count down before the next', (tester) async {
    final clock = FakeClock();
    await _start(tester, store: FakeAppLockStore.on(), clock: clock);
    for (var i = 0; i < 5; i++) {
      await _type(tester, '9999');
    }
    expect(
      find.text('Too many wrong PINs. Try again in 0:30.'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('pinKey.1')));
    await tester.pump();
    clock.now = clock.now.add(const Duration(seconds: 30));
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
    await _type(tester, '1234');
    expect(_lock, findsNothing);
  });

  testWidgets('Settings: turning it on sets a PIN, then offers the '
      'fingerprint', (tester) async {
    final c = await _start(tester);
    await _openSecurity(tester);
    expect(find.text('Change PIN'), findsNothing);
    await _tap(tester, find.byKey(const Key('securityAppLock')));
    await _type(tester, '12345');
    // 5 digits: the check key finishes it.
    await tester.tap(find.byKey(const Key('pinKey.corner')));
    await settle(tester);
    expect(find.text('Repeat your PIN'), findsOneWidget);
    await _type(tester, '12345');
    expect(find.text('Use your fingerprint too?'), findsOneWidget);
    await _tap(tester, find.text('Use fingerprint'));
    expect(find.byType(SecurityScreen), findsOneWidget);
    expect(find.byType(PinFlowScreen), findsNothing);
    final lock = c.read(appLockProvider).lock!;
    expect(lock.pinLength, 5);
    expect(lock.fingerprint, isTrue);
    expect(find.text('Change PIN'), findsOneWidget);
  });

  testWidgets('a fingerprint that cannot be saved is told, and the PIN stays '
      'on', (tester) async {
    final store = FakeAppLockStore();
    final c = await _start(tester, store: store);
    await _openSecurity(tester);
    await _tap(tester, find.byKey(const Key('securityAppLock')));
    await _type(tester, '1234');
    await tester.tap(find.byKey(const Key('pinKey.corner')));
    await settle(tester);
    await _type(tester, '1234');
    store.fails = true;
    await _tap(tester, find.text('Use fingerprint'));
    expect(find.byType(PinFlowScreen), findsNothing);
    expect(find.text("Couldn't save. Please try again."), findsOneWidget);
    expect(c.read(appLockProvider).lock!.fingerprint, isFalse);
  });

  testWidgets('PINs that differ turn amber, and the next digit starts over', (
    tester,
  ) async {
    final c = await _start(
      tester,
      biometrics: FakeBiometrics()..enrolled = false,
    );
    await _openSecurity(tester);
    await _tap(tester, find.byKey(const Key('securityAppLock')));
    await _type(tester, '1234');
    await tester.tap(find.byKey(const Key('pinKey.corner')));
    await settle(tester);
    await _type(tester, '1235');
    expect(find.text("The PINs don't match. Start again."), findsOneWidget);
    await _type(tester, '5678');
    expect(find.text('Set a PIN'), findsOneWidget);
    await tester.tap(find.byKey(const Key('pinKey.corner')));
    await settle(tester);
    await _type(tester, '5678');
    // No fingerprint on this phone: nothing to offer.
    expect(find.byType(PinFlowScreen), findsNothing);
    expect(c.read(appLockProvider).lock!.pinHash, 'plain:5678');
  });

  testWidgets('turning it off needs the PIN; closing keeps it on', (
    tester,
  ) async {
    final c = await _start(tester, store: FakeAppLockStore.on());
    await _type(tester, '1234');
    await _openSecurity(tester);
    await _tap(tester, find.byKey(const Key('securityAppLock')));
    await _type(tester, '0000');
    expect(find.text('Wrong PIN. Try again.'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    expect(c.read(appLockProvider).isOn, isTrue);
    await _tap(tester, find.byKey(const Key('securityAppLock')));
    await _type(tester, '1234');
    expect(c.read(appLockProvider).isOn, isFalse);
    expect(find.byType(PinFlowScreen), findsNothing);
  });

  testWidgets('Change PIN: current, new, repeat', (tester) async {
    final c = await _start(tester, store: FakeAppLockStore.on());
    await _type(tester, '1234');
    await _openSecurity(tester);
    await _tap(tester, find.text('Change PIN'));
    expect(find.text('Enter your current PIN'), findsOneWidget);
    await _type(tester, '1234');
    await _type(tester, '654321');
    await _type(tester, '654321');
    expect(find.byType(PinFlowScreen), findsNothing);
    expect(c.read(appLockProvider).lock!.pinHash, 'plain:654321');
  });

  testWidgets('Onboarding: Set a PIN turns it on and finishes', (tester) async {
    final c = await _start(
      tester,
      onboarded: false,
      biometrics: FakeBiometrics()..enrolled = false,
      language: 'ar',
    );
    await _tap(tester, find.text('متابعة'));
    await _tap(tester, find.text('متابعة'));
    await _tap(tester, find.text('تعيين رمز'));
    await _type(tester, '1234');
    await tester.tap(find.byKey(const Key('pinKey.corner')));
    await settle(tester);
    await _type(tester, '1234');
    expect(find.byType(MainShell), findsOneWidget);
    expect(_lock, findsNothing);
    expect(c.read(appLockProvider).isOn, isTrue);
  });

  testWidgets('a cold start flies the mark into the lock, then asks for the '
      'fingerprint', (tester) async {
    final biometrics = FakeBiometrics()..passes = false;
    await _start(
      tester,
      store: FakeAppLockStore.on(fingerprint: true),
      biometrics: biometrics,
      splash: true,
    );
    Future<void> ms(int ms) async {
      for (var t = 0; t < ms; t += 10) {
        await tester.pump(const Duration(milliseconds: 10));
      }
    }

    await ms(1000);
    expect(biometrics.asks, 0);
    await ms(150);
    // On its way: smaller than the splash's, not yet the lock's.
    final flying = tester
        .widgetList<QirshMark>(find.byType(QirshMark))
        .where((m) => m.size < 160 && m.size > 64);
    expect(flying, hasLength(1));
    await ms(250);
    expect(find.byKey(const Key('splash')), findsNothing);
    expect(tester.getSize(find.byKey(lockMarkKey)), const Size.square(64));
    expect(biometrics.asks, 1);
  });

  test('what is stored reads back the same', () {
    final lock = AppLock(
      pinHash: 'h',
      pinLength: 6,
      fingerprint: true,
      failures: 7,
      lastFailure: DateTime(2026, 12, 22, 9),
    );
    expect(AppLock.fromJson(lock.toJson()).toJson(), lock.toJson());
  });
}
