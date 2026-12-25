import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/backup_crypto.dart';
import 'package:qirsh/core/motion/page_route.dart';
import 'package:qirsh/core/widgets/pill_button.dart';
import 'package:qirsh/core/widgets/secret_field.dart';
import 'package:qirsh/data/merge_repository.dart';
import 'package:qirsh/data/phone_sync.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/features/backup/backup_providers.dart';
import 'package:qirsh/features/backup/conflicts_screen.dart';
import 'package:qirsh/features/backup/passphrase_screen.dart';
import 'package:qirsh/features/backup/recovery_code_screen.dart';
import 'package:qirsh/features/settings/security_screen.dart';
import 'package:qirsh/features/sync/sync_phone.dart';
import 'package:qirsh/features/sync/sync_start_screen.dart';
import 'package:qirsh/features/sync/sync_widgets.dart';

import '../helpers.dart';
import '../sync_helpers.dart';
import '../widget_helpers.dart';

/// The screens of a Sync (#168), each at 320x568 and text scale 1.3, where an
/// overflow fails the test, in both directions.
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

  late FakePhoneSync sync;
  late FakeSyncPhone phone;
  late FakeBackupStore store;

  setUp(() {
    sync = FakePhoneSync();
    phone = FakeSyncPhone();
    store = FakeBackupStore();
  });

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await settle(tester);
  }

  Future<ProviderContainer> open(WidgetTester tester) async {
    final c = makeContainer(
      backupStore: store,
      overrides: [
        phoneSyncProvider.overrideWithValue(sync),
        syncPhoneProvider.overrideWithValue(phone),
      ],
    );
    await tester.runAsync(
      () => c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP'),
    );
    await pumpQirsh(
      tester,
      c,
      textScale: 1.3,
      phoneStorage: {'locale': language},
    );
    unawaited(
      tester
          .state<NavigatorState>(find.byType(Navigator).last)
          .push(MotionPageRoute<void>(builder: (_) => const SecurityScreen())),
    );
    await settle(tester);
    await tester.scrollUntilVisible(
      find.byKey(const Key('syncRow')),
      150,
      scrollable: find
          .descendant(
            of: find.byType(SecurityScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tap(tester, find.byKey(const Key('syncRow')));
    expect(find.byType(SyncStartScreen), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(SyncStartScreen))),
      language == 'ar' ? TextDirection.rtl : TextDirection.ltr,
    );
    return c;
  }

  Finder pill(String key) => find.widgetWithText(PillButton, t(key));

  Finder text(String key) => find.text(t(key));

  Future<FakeTalk> show(WidgetTester tester, {bool oneWay = false}) async {
    if (oneWay) await tap(tester, find.text(t('syncOther')));
    await tap(tester, pill('syncShow'));
    expect(find.byType(SyncCode), findsOneWidget);
    return sync.talk;
  }

  Future<FakeTalk> scan(WidgetTester tester) async {
    await tap(tester, pill('syncScan'));
    phone.onCode!(syncInvite.toString());
    await settle(tester);
    return sync.talk..step(SyncStep.connected);
  }

  Future<void> ends(
    WidgetTester tester,
    FakeTalk talk,
    MergeResult? result,
  ) async {
    talk.end.complete(result);
    await settle(tester);
  }

  testWidgets('the start: both phones is picked, and nothing is asked of the '
      'phone yet', (tester) async {
    await open(tester);
    expect(text('syncIntro'), findsOneWidget);
    expect(text('syncOwnNote'), findsOneWidget);
    expect(phone.onCode, isNull);
    expect(sync.talks, isEmpty);
    expect((await show(tester)).oneWay, isFalse);
  });

  testWidgets('the phone that shows the code, from the scan to the end', (
    tester,
  ) async {
    await open(tester);
    final talk = await show(tester);
    expect(phone.screenOn, isTrue);
    for (final key in ['syncBoth', 'syncWaiting', 'syncCodeWhere']) {
      expect(text(key), findsOneWidget, reason: key);
    }
    talk.step(SyncStep.connected);
    await settle(tester);
    expect(text('syncConnected'), findsOneWidget);

    talk.step(SyncStep.copying);
    await settle(tester);
    expect(find.byType(SyncSteps), findsOneWidget);
    expect(text('syncStepSave'), findsOneWidget);
    expect(text('syncKeepOpen'), findsOneWidget);
    expect(pill('syncStop'), findsOneWidget);
    talk.step(SyncStep.checking);
    await settle(tester);
    expect(pill('syncStop'), findsOneWidget);

    talk.step(SyncStep.saving);
    await settle(tester);
    expect(text('syncAlmost'), findsOneWidget);
    expect(find.byType(PillButton), findsNothing);
    // Too late to leave, too.
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byType(SyncSteps), findsOneWidget);

    await ends(tester, talk, (changed: 34, conflicts: 0));
    expect(text('syncDone'), findsOneWidget);
    expect(find.textContaining('34'), findsOneWidget);
    expect(text('syncSharedKeys'), findsNothing);
    expect(phone.screenOn, isFalse);
    await tap(tester, pill('done'));
    expect(find.byType(SecurityScreen), findsOneWidget);
    expect(talk.stopped, isFalse);
  });

  testWidgets('a phone that only sends says that it did not change', (
    tester,
  ) async {
    await open(tester);
    final talk = await show(tester, oneWay: true);
    expect(talk.oneWay, isTrue);
    expect(text('syncOther'), findsOneWidget);
    talk.step(SyncStep.copying);
    await settle(tester);
    expect(text('syncStepSave'), findsNothing);
    await ends(tester, talk, null);
    expect(text('syncDoneOther'), findsOneWidget);
    expect(text('syncDoneOtherBody'), findsOneWidget);
    expect(text('syncChangedNone'), findsNothing);
  });

  testWidgets('the phone that scans confirms first, and only then starts', (
    tester,
  ) async {
    await open(tester);
    final talk = await scan(tester);
    final yes = talk.start(oneWay: false);
    await settle(tester);
    expect(text('syncAskBoth'), findsOneWidget);
    expect(tester.widget<PhonePair>(find.byType(PhonePair)).oneWay, isFalse);
    expect(find.textContaining(t('newerWins')), findsOneWidget);
    await tap(tester, pill('syncStart'));
    expect(await yes, isTrue);
    talk.step(SyncStep.copying);
    await settle(tester);
    await ends(tester, talk, (changed: 0, conflicts: 0));
    expect(text('syncDone'), findsOneWidget);
    expect(text('syncChangedNone'), findsOneWidget);
  });

  testWidgets('it says so when only this phone is updated, and Cancel starts '
      'nothing', (tester) async {
    await open(tester);
    final talk = await scan(tester);
    final yes = talk.start(oneWay: true);
    await settle(tester);
    expect(text('syncAskOne'), findsOneWidget);
    expect(pill('syncUpdateThis'), findsOneWidget);
    expect(tester.widget<PhonePair>(find.byType(PhonePair)).oneWay, isTrue);
    await tap(tester, pill('cancel'));
    expect(await yes, isFalse);
    expect(talk.stopped, isTrue);
    expect(find.byType(SyncStartScreen), findsOneWidget);
    expect(phone.screenOn, isFalse);
  });

  testWidgets('it waits with a word when the other phone has to type', (
    tester,
  ) async {
    await open(tester);
    final talk = await scan(tester);
    unawaited(talk.start(oneWay: false));
    await settle(tester);
    await tap(tester, pill('syncStart'));
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
    expect(text('syncConnected'), findsOneWidget);
  });

  testWidgets('a code that is not ours: the camera keeps looking', (
    tester,
  ) async {
    await open(tester);
    await tap(tester, pill('syncScan'));
    expect(find.text(t('syncScanHint')), findsOneWidget);
    phone.onCode!('https://example.com');
    await settle(tester);
    expect(find.text(t('syncNotACode')), findsOneWidget);
    expect(find.byKey(const Key('camera')), findsOneWidget);
    expect(sync.talks, isEmpty);
    phone.onCode!(syncInvite.toString());
    phone.onCode!(syncInvite.toString());
    await settle(tester);
    expect(sync.talks, hasLength(1));
    // One whose key is no key shows only when connecting.
    sync.talk.fails(SyncProblem.notACode);
    await settle(tester);
    expect(find.text(t('syncNotACode')), findsOneWidget);
    expect(find.byKey(const Key('camera')), findsOneWidget);
  });

  testWidgets('no camera: the phone\'s settings, or a code here', (
    tester,
  ) async {
    await open(tester);
    await tap(tester, pill('syncScan'));
    phone.onNoCamera!();
    await settle(tester);
    expect(text('syncCameraOff'), findsOneWidget);
    await tap(tester, pill('openPhoneSettings'));
    expect(phone.settingsOpened, 1);
    // Back from there, it looks again.
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await settle(tester);
    expect(find.byKey(const Key('camera')), findsOneWidget);
    phone.onNoCamera!();
    await settle(tester);
    // Not after its own question closed, or it would ask for ever.
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settle(tester);
    expect(text('syncCameraOff'), findsOneWidget);
    await tap(tester, pill('syncShowInstead'));
    expect(find.byType(SyncCode), findsOneWidget);
  });

  for (final showing in [true, false]) {
    final which = showing ? 'shows the code' : 'scanned';

    testWidgets('the secret on the phone that $which', (tester) async {
      await open(tester);
      final talk = showing ? await show(tester) : await scan(tester);
      var typed = talk.ask();
      await settle(tester);
      expect(text('syncSecret'), findsOneWidget);
      expect(text('syncSecretKeeps'), findsOneWidget);
      expect(tester.widget<PillButton>(pill('continue')).onPressed, isNull);
      await tester.enterText(find.byType(SecretField), 'not it');
      await tester.pump();
      await tap(tester, pill('continue'));
      expect((await typed)! as PassphraseSecret, isA<PassphraseSecret>());

      typed = talk.ask(triesLeft: 4);
      await settle(tester);
      expect(find.textContaining(t('syncWrongPassphrase')), findsOneWidget);
      expect(find.textContaining('4', findRichText: true), findsOneWidget);
      await tap(tester, find.text(t('useCodeInstead')));
      expect(text('syncSecretCode'), findsOneWidget);
      await tester.enterText(find.byType(SecretField), 'K7QM-2XRT');
      // The code reads left to right in Arabic too.
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).textDirection,
        TextDirection.ltr,
      );
      await tester.pump();
      await tap(tester, pill('continue'));
      expect(((await typed)! as RecoveryCodeSecret).text, 'K7QM-2XRT');

      await ends(tester, talk, (changed: 2, conflicts: 0));
      expect(text('syncSharedKeys'), findsOneWidget);
    });

    testWidgets('leaving the secret on the phone that $which stops it', (
      tester,
    ) async {
      await open(tester);
      final talk = showing ? await show(tester) : await scan(tester);
      final typed = talk.ask();
      await settle(tester);
      await tester.tap(find.byType(CloseButton));
      await settle(tester);
      expect(await typed, isNull);
      expect(talk.stopped, isTrue);
      expect(find.byType(SyncStartScreen), findsOneWidget);
    });

    for (final (problem, title, body) in [
      (SyncProblem.cannotConnect, 'syncCantReach', 'syncCantReachBody'),
      (SyncProblem.updateThisPhone, 'syncUpdateHere', 'syncUpdateHereBody'),
      (SyncProblem.updateOtherPhone, 'syncUpdateThere', 'syncUpdateThereBody'),
      if (showing)
        (SyncProblem.noPassphrase, 'syncNoPassphrase', 'syncNoPassphraseBody')
      else
        (
          SyncProblem.noPassphrase,
          'syncNoPassphraseOther',
          'syncNoPassphraseOtherBody',
        ),
      (SyncProblem.wrongSecret, 'syncTooMany', 'syncTooManyBody'),
      (SyncProblem.lost, 'syncLost', 'syncLostBody'),
      (SyncProblem.damaged, 'syncDamaged', 'syncDamagedBody'),
      if (!showing) (SyncProblem.lostLate, 'syncLost', 'syncLostLate'),
    ]) {
      testWidgets('${problem.name} on the phone that $which', (tester) async {
        await open(tester);
        final talk = showing ? await show(tester) : await scan(tester);
        talk.fails(problem);
        await settle(tester);
        expect(text(title), findsOneWidget);
        expect(text(body), findsOneWidget);
        if (problem == SyncProblem.lostLate) {
          expect(text('syncLostBody'), findsNothing);
        }
        expect(phone.screenOn, isFalse);
        await tester.tap(find.byType(CloseButton));
        await settle(tester);
        expect(find.byType(SyncStartScreen), findsOneWidget);
      });
    }

    testWidgets('trying again on the phone that $which', (tester) async {
      await open(tester);
      final talk = showing ? await show(tester) : await scan(tester);
      talk.fails(SyncProblem.lost);
      await settle(tester);
      await tap(tester, pill('tryAgain'));
      if (showing) {
        expect(find.byType(SyncCode), findsOneWidget);
        expect(sync.talks, hasLength(2));
      } else {
        expect(find.byKey(const Key('camera')), findsOneWidget);
      }
      expect(phone.screenOn, isTrue);
    });

    for (final late in [false, true]) {
      testWidgets('this phone failing ${late ? 'late ' : ''}when it $which', (
        tester,
      ) async {
        await open(tester);
        final talk = showing ? await show(tester) : await scan(tester);
        talk
          ..step(late ? SyncStep.saving : SyncStep.checking)
          ..end.completeError(const FileSystemException('no space left'));
        await settle(tester);
        expect(text('syncDamaged'), findsOneWidget);
        expect(
          text(late ? 'syncFailedLateBody' : 'syncFailedBody'),
          findsOneWidget,
        );
      });
    }
  }

  testWidgets('Stop closes it without a word', (tester) async {
    await open(tester);
    final talk = await show(tester);
    talk.step(SyncStep.copying);
    await settle(tester);
    await tap(tester, pill('syncStop'));
    expect(talk.stopped, isTrue);
    expect(find.byType(SyncStartScreen), findsOneWidget);
  });

  testWidgets('help while waiting: the code still works behind it, and a '
      'Backup file is the way out', (tester) async {
    await open(tester);
    var talk = await show(tester);
    await tap(tester, find.text(t('syncCantConnectLink')));
    expect(text('syncCantReach'), findsOneWidget);
    expect(text('syncHotspot3Sub'), findsOneWidget);
    expect(talk.stopped, isFalse);
    await tester.tap(find.byType(CloseButton));
    await settle(tester);
    expect(find.byType(SyncCode), findsOneWidget);

    // The phone's own back closes the help too, not the code.
    await tap(tester, find.text(t('syncCantConnectLink')));
    expect(text('syncCantReach'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byType(SyncCode), findsOneWidget);
    expect(talk.stopped, isFalse);

    await tap(tester, find.text(t('syncCantConnectLink')));
    talk.step(SyncStep.connected);
    await settle(tester);
    expect(text('syncConnected'), findsOneWidget);
    talk.fails(SyncProblem.cannotConnect);
    await settle(tester);
    await tap(tester, pill('tryAgain'));
    talk = sync.talk;
    await tap(tester, find.text(t('syncCantConnectLink')));
    await tap(tester, find.byKey(const Key('syncUseBackup')));
    expect(find.byType(SyncStartScreen), findsNothing);
    expect(find.byType(SecurityScreen), findsOneWidget);
    expect(talk.stopped, isTrue);
  });

  testWidgets('Stop does nothing once both phones are ready', (tester) async {
    await open(tester);
    final talk = await show(tester);
    talk.step(SyncStep.checking);
    await settle(tester);
    // The tap comes before the button is gone.
    talk.step(SyncStep.saving);
    await tester.tap(pill('syncStop'));
    await settle(tester);
    expect(text('syncAlmost'), findsOneWidget);
    await ends(tester, talk, (changed: 1, conflicts: 0));
    expect(text('syncDone'), findsOneWidget);
  });

  testWidgets('no network at all when showing the code', (tester) async {
    await open(tester);
    sync.cannotShow = const SyncException(SyncProblem.cannotConnect);
    await tap(tester, pill('syncShow'));
    expect(text('syncCantReach'), findsOneWidget);
    sync.cannotShow = null;
    await tap(tester, pill('tryAgain'));
    expect(find.byType(SyncCode), findsOneWidget);
  });

  testWidgets('Conflicts open the Conflicts screen', (tester) async {
    await open(tester);
    final talk = await show(tester);
    await ends(tester, talk, (changed: 34, conflicts: 3));
    expect(find.textContaining('3'), findsNWidgets(2));
    await tap(tester, pill('syncReview'));
    expect(find.byType(ConflictsScreen), findsOneWidget);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byType(SecurityScreen), findsOneWidget);
  });

  testWidgets('the first Passphrase is made on the phone that showed the code, '
      'kept once its code is saved, and a new code follows', (tester) async {
    await open(tester);
    final talk = await show(tester);
    talk.fails(SyncProblem.noPassphrase);
    await settle(tester);
    await tap(tester, pill('syncCreatePassphrase'));
    expect(find.byType(PassphraseScreen), findsOneWidget);
    expect(text('syncPassphraseIntro'), findsOneWidget);
    Future<void> reach(String key) => tester.scrollUntilVisible(
      find.byKey(Key(key)),
      100,
      scrollable: find
          .descendant(
            of: find.byType(PassphraseScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await reach('passphrase');
    await tester.enterText(
      find.byKey(const Key('passphrase')),
      'koshary with crispy onions',
    );
    await tester.pump();
    await reach('repeatPassphrase');
    await tester.enterText(
      find.byKey(const Key('repeatPassphrase')),
      'koshary with crispy onions',
    );
    await tester.pump();
    await tester.tap(pill('continueToCode'));
    for (
      var i = 0;
      i < 200 && find.byType(RecoveryCodeScreen).evaluate().isEmpty;
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)),
      );
      await tester.pump(const Duration(milliseconds: 25));
    }
    await settle(tester);
    expect(store.savedKeys, isNull);
    await tap(tester, pill('savedIt'));
    expect(store.savedKeys, isNotNull);
    expect(find.byType(SyncCode), findsOneWidget);
    expect(sync.talks, hasLength(2));
  });

  testWidgets('and the other phone scans it', (tester) async {
    await open(tester);
    final talk = await scan(tester);
    talk.fails(SyncProblem.noPassphrase);
    await settle(tester);
    expect(pill('syncCreatePassphrase'), findsNothing);
    await tap(tester, pill('syncScan'));
    expect(find.byKey(const Key('camera')), findsOneWidget);
  });
}
