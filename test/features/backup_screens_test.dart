import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/backup_crypto.dart';
import 'package:qirsh/core/motion/page_route.dart';
import 'package:qirsh/core/widgets/pill_button.dart';
import 'package:qirsh/core/widgets/secret_field.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/features/backup/backup_providers.dart';
import 'package:qirsh/features/backup/passphrase_screen.dart';
import 'package:qirsh/features/backup/recovery_code_screen.dart';
import 'package:qirsh/features/settings/security_screen.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

const _passphrase = 'ful with a lot of tahini';

/// Runs real work (the encryption, temporary databases) until [done].
Future<void> _until(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 200 && !done(); i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
    await tester.pump(const Duration(milliseconds: 25));
  }
  expect(done(), isTrue, reason: 'still waiting');
  await settle(tester);
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await settle(tester);
}

Finder _row(String key) => find.byKey(Key(key));

/// The Security screen at a large text size, tall enough to need no scrolling
/// unless [small].
Future<ProviderContainer> _open(
  WidgetTester tester, {
  FakeBackupStore? store,
  FakePhoneFiles? files,
  String language = 'en',
  bool small = false,
}) async {
  final c = makeContainer(backupStore: store, phoneFiles: files);
  await tester.runAsync(
    () => c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP'),
  );
  await tester.runAsync(() => latest(c, settingsProvider.future));
  await pumpQirsh(
    tester,
    c,
    textScale: 1.3,
    phoneStorage: {'locale': language},
  );
  if (!small) tester.view.physicalSize = const Size(360, 1500);
  tester
      .state<NavigatorState>(find.byType(Navigator).last)
      .push(MotionPageRoute<void>(builder: (_) => const SecurityScreen()));
  await settle(tester);
  return c;
}

Future<Uint8List> _backup(
  WidgetTester tester,
  ProviderContainer c,
  FakeBackupStore store,
) async => (await tester.runAsync(() async {
  store.savedKeys = await const BackupCrypto().newKeys(
    passphrase: _passphrase,
    recoveryCode: BackupCrypto.newRecoveryCode(),
  );
  return (await c.read(backupRepositoryProvider).export(store.savedKeys!)).file;
}))!;

String _currency(ProviderContainer c) =>
    c.read(settingsProvider).value!.defaultCurrency;

void main() {
  testWidgets('the first export sets a Passphrase, shows the Recovery Code, '
      'then saves the file; the next only saves', (tester) async {
    final store = FakeBackupStore();
    final files = FakePhoneFiles();
    await _open(tester, store: store, files: files);
    expect(find.text('No Backup yet'), findsOneWidget);
    expect(_row('recoveryCodeRow'), findsNothing);

    await _tap(tester, _row('exportBackup'));
    expect(find.byType(PassphraseScreen), findsOneWidget);
    VoidCallback? go() => tester
        .widget<PillButton>(
          find.widgetWithText(PillButton, 'Continue to Recovery Code'),
        )
        .onPressed;
    expect(go(), isNull);
    await tester.enterText(_row('passphrase'), 'short');
    await tester.enterText(_row('repeatPassphrase'), 'short');
    await tester.pump();
    expect(find.text('Too short: 8 characters or more'), findsOneWidget);
    expect(go(), isNull);
    await tester.enterText(_row('passphrase'), _passphrase);
    await tester.pump();
    expect(find.text('Very strong'), findsOneWidget);
    expect(find.text("These don't match yet"), findsOneWidget);
    expect(go(), isNull);
    await tester.enterText(_row('repeatPassphrase'), _passphrase);
    await tester.pump();
    go()!();
    await _until(
      tester,
      () => find.byType(RecoveryCodeScreen).evaluate().isNotEmpty,
    );
    // Not kept until the user says it is saved.
    expect(store.savedKeys, isNull);

    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    await _tap(tester, find.text('Copy'));
    expect(copied, matches(RegExp(r'^(\w{4}-){5}\w{4}$')));
    await tester.ensureVisible(find.text('Save as image'));
    await tester.tap(find.text('Save as image'));
    await _until(tester, () => files.saved.isNotEmpty);
    final png = files.saved.remove('qirsh-recovery-code.png')!;
    expect(png.sublist(1, 4), ascii.encode('PNG'));

    await tester.tap(find.text("I've saved it"));
    await _until(tester, () => files.saved.isNotEmpty);
    await _until(tester, () => find.text('Backup saved').evaluate().isNotEmpty);
    expect(files.saved.keys.single, 'qirsh-2026-12-12.qirsh');
    expect(BackupCrypto.formatCode(store.savedKeys!.recoveryCode), copied);
    expect(find.textContaining('Last: Sat, Dec 12'), findsOneWidget);

    files.saved.clear();
    await tester.tap(_row('exportBackup'));
    await _until(tester, () => files.saved.isNotEmpty);
    expect(find.byType(PassphraseScreen), findsNothing);
  });

  testWidgets('the last export shows its record count grouped', (tester) async {
    await _open(
      tester,
      store: FakeBackupStore()
        ..last = (made: DateTime(2026, 12, 6), records: 2418),
    );
    expect(find.text('Last: Sun, Dec 6, 2026 · 2,418 records'), findsOneWidget);
  });

  testWidgets('leaving before the code is saved keeps nothing', (tester) async {
    final store = FakeBackupStore();
    final files = FakePhoneFiles();
    await _open(tester, store: store, files: files);
    await _tap(tester, _row('exportBackup'));
    await tester.enterText(_row('passphrase'), _passphrase);
    await tester.enterText(_row('repeatPassphrase'), _passphrase);
    await tester.pump();
    await tester.tap(find.byType(PillButton));
    await _until(
      tester,
      () => find.byType(RecoveryCodeScreen).evaluate().isNotEmpty,
    );
    await tester.tap(find.byType(CloseButton));
    await settle(tester);
    expect(store.savedKeys, isNull);
    expect(files.saved, isEmpty);
    expect(find.text('No Backup yet'), findsOneWidget);
  });

  for (final byCode in [false, true]) {
    testWidgets('Replace Import warns with the counts, refuses a wrong secret, '
        'then restores with the ${byCode ? 'Recovery Code' : 'Passphrase'}', (
      tester,
    ) async {
      final store = FakeBackupStore();
      final files = FakePhoneFiles();
      final c = await _open(tester, store: store, files: files);
      files.picks = await _backup(tester, c, store);
      await tester.runAsync(
        () => c.read(settingsRepositoryProvider).setDisplayCurrency('USD'),
      );
      await settle(tester);
      String? display() => c.read(settingsProvider).value!.displayCurrency;
      expect(display(), 'USD');

      await tester.ensureVisible(_row('replaceImport'));
      await tester.tap(_row('replaceImport'));
      await _until(
        tester,
        () => find
            .text('Replace everything on this phone?')
            .evaluate()
            .isNotEmpty,
      );
      expect(find.textContaining('Sat, Dec 12'), findsOneWidget);
      expect(find.textContaining('records'), findsNWidgets(2));
      if (byCode) await _tap(tester, find.text('Use Recovery Code instead'));
      final field = find.byType(SecretField);
      await tester.enterText(field, 'not the right one');
      await tester.pump();
      await tester.ensureVisible(find.text('Wipe and restore'));
      await tester.tap(find.text('Wipe and restore'));
      await _until(
        tester,
        () => find.text("That didn't open it").evaluate().isNotEmpty,
      );
      expect(display(), 'USD');
      await tester.enterText(
        field,
        byCode
            ? BackupCrypto.formatCode(store.savedKeys!.recoveryCode)
            : _passphrase,
      );
      await tester.pump();
      await tester.ensureVisible(find.text('Try again'));
      await tester.tap(find.text('Try again'));
      await _until(
        tester,
        () => find.text('Backup restored').evaluate().isNotEmpty,
      );
      expect(display(), isNull);
      expect(_currency(c), 'EGP');
    });
  }

  testWidgets('Cancel, and a file that is not a Backup, change nothing', (
    tester,
  ) async {
    final files = FakePhoneFiles()..picks = Uint8List.fromList([1, 2, 3]);
    final store = FakeBackupStore();
    final c = await _open(tester, store: store, files: files);
    await _tap(tester, _row('replaceImport'));
    expect(find.text("This file isn't a Qirsh Backup."), findsOneWidget);
    files.picks = await _backup(tester, c, store);
    await _tap(tester, _row('replaceImport'));
    await _tap(tester, find.text('Cancel'));
    expect(find.text('Replace everything on this phone?'), findsNothing);
    expect(_currency(c), 'EGP');
  });

  testWidgets('Change Passphrase needs the current one and keeps the '
      'Recovery Code', (tester) async {
    final store = FakeBackupStore();
    store.savedKeys = await tester.runAsync(
      () => const BackupCrypto().newKeys(
        passphrase: _passphrase,
        recoveryCode: BackupCrypto.newRecoveryCode(),
      ),
    );
    final code = store.savedKeys!.recoveryCode;
    await _open(tester, store: store);
    await _tap(tester, _row('changePassphrase'));
    await tester.enterText(_row('currentPassphrase'), 'wrong one');
    await tester.enterText(_row('passphrase'), 'another four words here');
    await tester.enterText(_row('repeatPassphrase'), 'another four words here');
    await tester.pump();
    await tester.tap(find.byType(PillButton));
    await _until(
      tester,
      () => find
          .text('Check capitals and spaces, then try again')
          .evaluate()
          .isNotEmpty,
    );
    await tester.enterText(_row('currentPassphrase'), _passphrase);
    await tester.pump();
    await tester.tap(find.byType(PillButton));
    await tester.pump();
    // What is typed or tapped while it works changes nothing.
    for (final field in tester.widgetList<SecretField>(
      find.byType(SecretField),
    )) {
      expect(field.enabled, isFalse);
      field.controller.text = 'typed too late';
    }
    await tester.tap(find.byType(CloseButton));
    await tester.pump();
    expect(find.byType(PassphraseScreen), findsOneWidget);
    await _until(
      tester,
      () => find.byType(PassphraseScreen).evaluate().isEmpty,
    );
    expect(store.savedKeys!.recoveryCode, code);
    expect(
      await tester.runAsync(
        () => const BackupCrypto().opens(
          store.savedKeys!,
          'another four words here',
        ),
      ),
      isTrue,
    );
  });

  testWidgets('Arabic on a small phone: every Backup screen fits and '
      'scrolls', (tester) async {
    Future<void> reach(Finder finder) => tester.scrollUntilVisible(
      finder,
      80,
      scrollable: find.byType(Scrollable).last,
    );
    final store = FakeBackupStore();
    final files = FakePhoneFiles();
    final c = await _open(
      tester,
      store: store,
      files: files,
      language: 'ar',
      small: true,
    );
    Finder list(Type screen) => find
        .descendant(of: find.byType(screen), matching: find.byType(Scrollable))
        .first;
    await _tap(tester, _row('exportBackup'));
    expectRtl(tester, PassphraseScreen);
    for (final key in ['passphrase', 'repeatPassphrase']) {
      await tester.scrollUntilVisible(
        _row(key),
        80,
        scrollable: list(PassphraseScreen),
      );
      await tester.enterText(_row(key), 'فول بالطحينة كل يوم جمعة');
      await tester.pump();
    }
    await tester.tap(find.byType(PillButton));
    await _until(
      tester,
      () => find.byType(RecoveryCodeScreen).evaluate().isNotEmpty,
    );
    expectRtl(tester, RecoveryCodeScreen);
    await tester.scrollUntilVisible(
      _row('recoveryCode'),
      80,
      scrollable: list(RecoveryCodeScreen),
    );
    // The code itself reads left to right.
    expect(
      tester.widget<Text>(_row('recoveryCode')).textDirection,
      TextDirection.ltr,
    );
    await tester.tap(find.byType(CloseButton));
    await settle(tester);
    files.picks = await _backup(tester, c, store);
    await reach(_row('replaceImport'));
    await _tap(tester, _row('replaceImport'));
    expect(find.text('استبدال كل ما على هذا الهاتف؟'), findsOneWidget);
  });
}
