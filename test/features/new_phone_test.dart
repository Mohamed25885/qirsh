import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/digits.dart';
import 'package:qirsh/core/widgets/pill_button.dart';
import 'package:qirsh/core/widgets/secret_field.dart';
import 'package:qirsh/data/phone_sync.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/features/backup/backup_providers.dart';
import 'package:qirsh/features/home/home_screen.dart';
import 'package:qirsh/features/onboarding/onboarding_screen.dart';
import 'package:qirsh/features/onboarding/setting_up.dart';
import 'package:qirsh/features/sync/new_phone_screen.dart';
import 'package:qirsh/features/sync/sync_phone.dart';
import 'package:qirsh/features/sync/sync_widgets.dart';

import '../helpers.dart';
import '../sync_helpers.dart';
import '../widget_helpers.dart';

/// A new phone gets everything from the other one, during Onboarding (#169),
/// at 320x568 and text scale 1.3 in both directions.
void main() {
  for (final language in ['en', 'ar']) {
    group(language, () => _tests(language));
  }
}

void _tests(String language) {
  final words = jsonDecode(
    File('assets/translations/$language.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  String t(String key) => words[key] as String;
  Finder text(String key) => find.text(t(key));
  Finder pill(String key) => find.widgetWithText(PillButton, t(key));

  late FakePhoneSync sync;
  late FakeSyncPhone phone;
  late ProviderContainer c;

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await settle(tester);
  }

  /// To the steps, and with [scan] through the scan.
  Future<void> open(WidgetTester tester, {bool scan = true}) async {
    sync = FakePhoneSync();
    phone = FakeSyncPhone();
    c = makeContainer(
      overrides: [
        phoneSyncProvider.overrideWithValue(sync),
        syncPhoneProvider.overrideWithValue(phone),
      ],
    );
    await pumpQirsh(
      tester,
      c,
      textScale: 1.3,
      phoneStorage: {'locale': language},
    );
    await tap(tester, pill('welcomeOther'));
    expect(find.byType(NewPhoneScreen), findsOneWidget);
    if (!scan) return;
    await tap(tester, pill('newPhoneScan'));
    phone.onCode!(syncInvite.toString());
    await settle(tester);
    sync.talk.step(SyncStep.connected);
  }

  Future<void> expectWelcome(WidgetTester tester) async {
    expect(find.byType(NewPhoneScreen), findsNothing);
    expect(pill('welcomeOther'), findsOneWidget);
    expect(c.read(settingUpProvider), isFalse);
    expect(
      await tester.runAsync(() => latest(c, settingsProvider.future)),
      isNull,
    );
  }

  /// What the real Sync leaves in the database.
  Future<void> arrives(WidgetTester tester) async {
    await tester.runAsync(
      () => c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'USD'),
    );
    sync.talk.end.complete((changed: 2418, conflicts: 0));
    await settle(tester);
  }

  testWidgets('the steps on the other phone, and back to Welcome', (
    tester,
  ) async {
    await open(tester, scan: false);
    expect(
      Directionality.of(tester.element(find.byType(NewPhoneScreen))),
      language == 'ar' ? TextDirection.rtl : TextDirection.ltr,
    );
    for (final key in ['newPhone', 'newPhone1', 'newPhone2', 'newPhone3']) {
      expect(text(key), findsOneWidget, reason: key);
    }
    expect(text('sameWifi'), findsOneWidget);
    // The camera is only asked for on the tap.
    expect(phone.onCode, isNull);
    await tap(tester, find.byType(BackButton));
    await expectWelcome(tester);
  });

  testWidgets('everything arrives, then digits and App Lock, then Home', (
    tester,
  ) async {
    await open(tester);
    var started = false;
    // The other phone may pick either way: this one gets everything.
    unawaited(sync.talk.start(oneWay: false).then((yes) => started = yes));
    await settle(tester);
    expect(text('newPhoneAsk'), findsOneWidget);
    expect(tester.widget<PhonePair>(find.byType(PhonePair)).oneWay, isTrue);
    expect(find.textContaining(t('newerWins')), findsNothing);
    await tap(tester, pill('newPhoneStart'));
    expect(started, isTrue);

    final typed = sync.talk.ask();
    await settle(tester);
    await tester.enterText(find.byType(SecretField), 'four calm words');
    await tester.pump();
    await tap(tester, pill('continue'));
    expect(await typed, isNotNull);
    sync.talk.step(SyncStep.saving);
    await settle(tester);
    await arrives(tester);

    // The data is here, but Home waits until this is over.
    expect(find.byType(HomeScreen), findsNothing);
    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(text('newPhoneDone'), findsOneWidget);
    expect(find.textContaining('2,418'), findsOneWidget);
    expect(find.textContaining('USD'), findsOneWidget);
    expect(text('syncSharedKeys'), findsOneWidget);
    expect(text('countTitle'), findsNothing);
    await tap(tester, text('digitsArabicIndic'));
    expect(
      await tester.runAsync(() => c.read(arabicIndicDigitsProvider.future)),
      isTrue,
    );

    await tap(tester, pill('continue'));
    expect(text('lockTitle'), findsOneWidget);
    await tap(tester, find.byType(BackButton));
    expect(text('newPhoneDone'), findsOneWidget);
    await tap(tester, pill('continue'));
    await tap(tester, pill('notNow'));
    expect(find.byType(HomeScreen), findsOneWidget);
    // Its own Default Currency and wallets, untouched by this phone's.
    final settings = await tester.runAsync(
      () => latest(c, settingsProvider.future),
    );
    expect(settings!.defaultCurrency, 'USD');
  });

  for (final (problem, title) in [
    (SyncProblem.cannotConnect, 'syncCantReach'),
    (SyncProblem.updateThisPhone, 'syncUpdateHere'),
    (SyncProblem.updateOtherPhone, 'syncUpdateThere'),
    (SyncProblem.noPassphrase, 'syncNoPassphraseOther'),
    (SyncProblem.wrongSecret, 'syncTooMany'),
    (SyncProblem.lost, 'syncLost'),
    (SyncProblem.lostLate, 'syncLost'),
    (SyncProblem.damaged, 'syncDamaged'),
  ]) {
    testWidgets('${problem.name} says why, and leads back to Welcome', (
      tester,
    ) async {
      await open(tester);
      sync.talk.fails(problem);
      await settle(tester);
      expect(text(title), findsOneWidget);
      // Importing a Backup comes after Onboarding.
      expect(find.byKey(const Key('syncUseBackup')), findsNothing);
      await tap(tester, pill('backToWelcome'));
      await expectWelcome(tester);
    });
  }

  testWidgets('a refused camera leads to the settings or to Welcome', (
    tester,
  ) async {
    await open(tester, scan: false);
    await tap(tester, pill('newPhoneScan'));
    phone.onNoCamera!();
    await settle(tester);
    // This phone has nothing to show a code for.
    expect(pill('syncShowInstead'), findsNothing);
    await tap(tester, pill('backToWelcome'));
    await expectWelcome(tester);
  });

  testWidgets('stopping halfway leads back to Welcome', (tester) async {
    await open(tester);
    unawaited(sync.talk.start(oneWay: true));
    await settle(tester);
    await tap(tester, pill('cancel'));
    expect(sync.talk.stopped, isTrue);
    await expectWelcome(tester);

    // And it can be tried again.
    await tap(tester, pill('welcomeOther'));
    await tap(tester, pill('newPhoneScan'));
    phone.onCode!(syncInvite.toString());
    await settle(tester);
    sync.talk.step(SyncStep.copying);
    await settle(tester);
    await tap(tester, pill('syncStop'));
    await expectWelcome(tester);
  });

  testWidgets('what did arrive is kept when the end of it fails', (
    tester,
  ) async {
    await open(tester);
    sync.talk.step(SyncStep.saving);
    await tester.runAsync(
      () => c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'USD'),
    );
    sync.talk.end.completeError(const FileSystemException('full'));
    await settle(tester);
    await tap(tester, pill('backToWelcome'));
    // Welcome would set a Default Currency over the one that came.
    expect(find.byType(HomeScreen), findsOneWidget);
  });
}
