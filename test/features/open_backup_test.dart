import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/backup_crypto.dart';
import 'package:qirsh/core/motion/page_route.dart';
import 'package:qirsh/core/widgets/radio_option.dart';
import 'package:qirsh/core/widgets/secret_field.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/merge.dart';
import 'package:qirsh/features/app_lock/app_lock_providers.dart';
import 'package:qirsh/features/backup/backup_providers.dart';
import 'package:qirsh/features/backup/conflicts_screen.dart';
import 'package:qirsh/features/backup/opened_backup_sheet.dart';
import 'package:qirsh/features/onboarding/onboarding_screen.dart';
import 'package:qirsh/features/settings/security_screen.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

const _passphrase = 'ful with a lot of tahini';

class _Opened extends SilentIncoming {
  final files = StreamController<Uint8List?>();
  @override
  Stream<Uint8List?> get openedFiles => files.stream;
}

/// Runs real work (the encryption, temporary databases) until [finder] finds
/// something, or nothing with [gone].
Future<void> _until(
  WidgetTester tester,
  Finder finder, {
  bool gone = false,
}) async {
  for (var i = 0; i < 200 && finder.evaluate().isEmpty != gone; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
    await tester.pump(const Duration(milliseconds: 25));
  }
  expect(finder, gone ? findsNothing : findsWidgets);
  await settle(tester);
}

/// Time for something that must not happen.
Future<void> _wait(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 200)),
  );
  await settle(tester);
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await settle(tester);
}

final _sheet = find.byType(OpenedBackupSheet);

void main() {
  late _Opened incoming;
  late BackupKeys keys;
  setUp(() => incoming = _Opened());

  Future<ProviderContainer> open(
    WidgetTester tester, {
    String language = 'en',
    bool onboarded = true,
    FakeAppLockStore? lock,
    FakePhoneFiles? files,
    Future<void> Function(ProviderContainer)? seed,
  }) async {
    final c = makeContainer(
      incoming: incoming,
      appLockStore: lock,
      phoneFiles: files,
    );
    await tester.runAsync(() async {
      if (onboarded) {
        await c
            .read(settingsRepositoryProvider)
            .completeOnboarding(defaultCurrency: 'EGP');
      }
      await seed?.call(c);
      await latest(c, settingsProvider.future);
    });
    await pumpQirsh(
      tester,
      c,
      textScale: 1.3,
      phoneStorage: {'locale': language},
    );
    return c;
  }

  Future<Uint8List> backup(ProviderContainer c) async {
    keys = await const BackupCrypto().newKeys(
      now: DateTime.utc(2026, 12),
      passphrase: _passphrase,
      recoveryCode: BackupCrypto.newRecoveryCode(),
    );
    return (await c.read(backupRepositoryProvider).export(keys)).file;
  }

  /// A Backup made before the Display Currency was set to USD, and [open]ed.
  Future<ProviderContainer> openWithBackup(
    WidgetTester tester, {
    String language = 'en',
    FakeAppLockStore? lock,
  }) async {
    late Uint8List file;
    final c = await open(
      tester,
      language: language,
      lock: lock,
      seed: (c) async {
        file = await backup(c);
        await c.read(settingsRepositoryProvider).setDisplayCurrency('USD');
      },
    );
    incoming.files.add(file);
    return c;
  }

  Future<void> enter(WidgetTester tester, String secret, String button) async {
    await tester.enterText(find.byType(SecretField), secret);
    await tester.pump();
    await tester.ensureVisible(find.text(button).last);
    await tester.tap(find.text(button).last);
    await _until(tester, find.byType(SecretField), gone: true);
  }

  testWidgets('an opened Backup asks how to import it, Merge first, and can '
      'be cancelled', (tester) async {
    await openWithBackup(tester);
    await _until(tester, _sheet);
    expect(find.text('Import this Backup?'), findsOneWidget);
    expect(find.textContaining('Sat, Dec 12, 2026 · '), findsOneWidget);
    expect(find.textContaining(' records'), findsOneWidget);
    bool picked(String title) => tester
        .widget<RadioOption>(find.widgetWithText(RadioOption, title))
        .selected;
    expect(picked('Merge Import'), isTrue);
    expect(picked('Replace Import'), isFalse);
    // Only a Merge can meet a Conflict.
    expect(find.text('Newer wins'), findsOneWidget);
    await _tap(tester, find.text('Replace Import'));
    expect(picked('Replace Import'), isTrue);
    expect(find.text('Newer wins').hitTestable(), findsNothing);
    await _tap(tester, find.text('Cancel'));
    await _wait(tester);
    expect(_sheet, findsNothing);
    expect(find.byType(SecretField), findsNothing);
  });

  for (final byCode in [false, true]) {
    testWidgets('Replace Import from an opened file warns, then restores with '
        'the ${byCode ? 'Recovery Code' : 'Passphrase'}', (tester) async {
      final c = await openWithBackup(tester);
      await _until(tester, _sheet);
      await _tap(tester, find.text('Replace Import'));
      await _tap(tester, find.text('Continue'));
      await _until(tester, find.text('Replace everything on this phone?'));
      expect(c.read(settingsProvider).value!.displayCurrency, 'USD');
      if (byCode) await _tap(tester, find.text('Use Recovery Code instead'));
      await enter(
        tester,
        byCode ? BackupCrypto.formatCode(keys.recoveryCode) : _passphrase,
        'Wipe and restore',
      );
      await _until(tester, find.text('Backup restored'));
      expect(c.read(settingsProvider).value!.displayCurrency, isNull);
      expect(_sheet, findsNothing);
    });

    testWidgets('Merge Import from an opened file works with the '
        '${byCode ? 'Recovery Code' : 'Passphrase'}', (tester) async {
      final c = await openWithBackup(tester);
      await _until(tester, _sheet);
      await _tap(tester, find.text('Continue'));
      await _until(tester, find.text('Merge this Backup?'));
      if (byCode) await _tap(tester, find.text('Use Recovery Code instead'));
      await enter(
        tester,
        byCode ? BackupCrypto.formatCode(keys.recoveryCode) : _passphrase,
        'Merge',
      );
      await _until(
        tester,
        find.text('Nothing to add: this phone is up to date'),
      );
      expect(c.read(settingsProvider).value!.displayCurrency, 'USD');
    });
  }

  testWidgets('Ask me on the sheet is the Security screen setting, and opens '
      'the Conflicts', (tester) async {
    late Uint8List file;
    final c = await open(
      tester,
      seed: (c) async => file = await conflictingBackup(c, _passphrase),
    );
    incoming.files.add(file);
    await _until(tester, _sheet);
    await _tap(tester, find.text('Ask me'));
    expect(c.read(conflictPolicyProvider).value, ConflictPolicy.askMe);
    await _tap(tester, find.text('Continue'));
    await _until(tester, find.byType(SecretField));
    await enter(tester, _passphrase, 'Merge');
    await _until(tester, find.byType(ConflictsScreen));
  });

  testWidgets('a wrong, damaged or unreadable file says so and asks '
      'nothing', (tester) async {
    final c = await open(tester);
    incoming.files.add(Uint8List.fromList([1, 2, 3]));
    await _until(tester, find.text("This file isn't a Qirsh Backup."));
    ScaffoldMessenger.of(tester.element(find.byType(Scaffold).first))
        .removeCurrentSnackBar();
    await settle(tester);
    // It may have been a shared photo.
    incoming.files.add(null);
    await _until(tester, find.text("Couldn't open that file."));
    expect(_sheet, findsNothing);
    expect(c.read(settingsProvider).value!.defaultCurrency, 'EGP');
  });

  testWidgets('two files are asked about one after the other', (tester) async {
    late Uint8List file;
    await open(tester, seed: (c) async => file = await backup(c));
    incoming.files
      ..add(file)
      ..add(file);
    await _until(tester, _sheet);
    expect(_sheet, findsOneWidget);
    await _tap(tester, find.text('Cancel'));
    await _until(tester, _sheet);
    expect(_sheet, findsOneWidget);
    await _tap(tester, find.text('Cancel'));
    await _wait(tester);
    expect(_sheet, findsNothing);
  });

  testWidgets('it waits for an import from the Security screen, its file '
      'picker too', (tester) async {
    late Uint8List file;
    final picking = Completer<void>();
    final files = FakePhoneFiles()..picking = picking;
    await open(
      tester,
      files: files,
      seed: (c) async => files.picks = file = await backup(c),
    );
    tester
        .state<NavigatorState>(find.byType(Navigator).last)
        .push(MotionPageRoute<void>(builder: (_) => const SecurityScreen()));
    await settle(tester);
    final row = find.byKey(const Key('mergeImport'));
    await tester.scrollUntilVisible(
      row,
      80,
      scrollable: find.byType(Scrollable).last,
    );
    await _tap(tester, row);
    incoming.files.add(file);
    await _wait(tester);
    expect(_sheet, findsNothing);
    picking.complete();
    await _until(tester, find.byType(SecretField));
    await _wait(tester);
    expect(_sheet, findsNothing);
    await _tap(tester, find.text('Cancel'));
    await _until(tester, _sheet);
  });

  testWidgets('with App Lock on it waits for the PIN', (tester) async {
    final c = await openWithBackup(tester, lock: FakeAppLockStore.on());
    await _wait(tester);
    expect(_sheet, findsNothing);
    expect(find.text('Import this Backup?'), findsNothing);
    await tester.runAsync(
      () => c.read(appLockProvider.notifier).unlock('1234'),
    );
    await _until(tester, _sheet);
  });

  testWidgets('before Qirsh is set up it waits for that', (tester) async {
    late Uint8List file;
    final other = makeContainer(node: 'other');
    await tester.runAsync(() async {
      await other
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'USD');
      file = await backup(other);
    });
    final c = await open(tester, onboarded: false);
    incoming.files.add(file);
    await _wait(tester);
    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(_sheet, findsNothing);
    await tester.runAsync(
      () => c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP'),
    );
    await _until(tester, _sheet);
    expect(find.byType(OnboardingScreen), findsNothing);
  });

  testWidgets('Arabic on a small phone: the sheet fits', (tester) async {
    await openWithBackup(tester, language: 'ar');
    await _until(tester, _sheet);
    expectRtl(tester, OpenedBackupSheet);
    expect(find.text('استيراد هذه النسخة الاحتياطية؟'), findsOneWidget);
    await _tap(tester, find.text('متابعة'));
    await _until(tester, find.byType(SecretField));
  });
}
