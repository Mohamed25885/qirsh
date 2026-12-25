import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/backup_crypto.dart';
import 'package:qirsh/core/motion/page_route.dart';
import 'package:qirsh/core/widgets/pill_button.dart';
import 'package:qirsh/core/widgets/rows.dart';
import 'package:qirsh/core/widgets/secret_field.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/features/backup/backup_providers.dart';
import 'package:qirsh/features/backup/conflicts_screen.dart';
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
  // Before the screen opens: its live queries would wait for the test's own
  // clock while this waits for them.
  Future<void> Function(ProviderContainer)? seed,
}) async {
  final c = makeContainer(backupStore: store, phoneFiles: files);
  await tester.runAsync(
    () => c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP'),
  );
  if (seed != null) await tester.runAsync(() => seed(c));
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
    now: DateTime.utc(2026, 12),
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
        now: DateTime.utc(2026, 12),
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

  for (final language in ['en', 'ar']) {
    testWidgets('a lost phone: the new Passphrase and Recovery Code are kept '
        'only once the code is saved ($language)', (tester) async {
      final store = FakeBackupStore();
      store.savedKeys = await tester.runAsync(
        () => const BackupCrypto().newKeys(
          now: DateTime.utc(2026, 12),
          passphrase: _passphrase,
          recoveryCode: BackupCrypto.newRecoveryCode(),
        ),
      );
      final before = store.savedKeys!;
      await _open(tester, store: store, language: language);
      await _tap(tester, _row('changePassphrase'));
      await tester.enterText(_row('currentPassphrase'), _passphrase);
      await tester.enterText(_row('passphrase'), 'another four words here');
      await tester.enterText(
        _row('repeatPassphrase'),
        'another four words here',
      );
      await _tap(tester, _row('lostPhone'));
      Future<String> toCode() async {
        await tester.tap(find.byType(PillButton));
        await _until(
          tester,
          () => find.byType(RecoveryCodeScreen).evaluate().isNotEmpty,
        );
        final screen = tester.widget<RecoveryCodeScreen>(
          find.byType(RecoveryCodeScreen),
        );
        expect(screen.replaces, isTrue);
        return screen.code;
      }

      expect(await toCode(), isNot(before.recoveryCode));
      await tester.tap(find.byType(CloseButton));
      await settle(tester);
      expect(find.byType(PassphraseScreen), findsOneWidget);
      expect(store.savedKeys, same(before));

      final code = await toCode();
      expect(store.savedKeys, same(before));
      await tester.tap(find.byType(PillButton).last);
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
  }

  /// The Security screen of a phone with three Conflicts in the picked file.
  Future<ProviderContainer> conflicted(
    WidgetTester tester, {
    String language = 'en',
    bool small = false,
  }) {
    final files = FakePhoneFiles();
    return _open(
      tester,
      files: files,
      language: language,
      small: small,
      seed: (c) async => files.picks = await conflictingBackup(c, _passphrase),
    );
  }

  Future<void> merge(WidgetTester tester) async {
    await tester.scrollUntilVisible(
      _row('mergeImport'),
      80,
      scrollable: find.byType(Scrollable).last,
    );
    // Clear of the title bar.
    await Scrollable.ensureVisible(
      tester.element(_row('mergeImport')),
      alignment: 0.5,
    );
    await tester.pump();
    await tester.tap(_row('mergeImport'));
    await _until(tester, () => find.byType(SecretField).evaluate().isNotEmpty);
    await tester.enterText(find.byType(SecretField), _passphrase);
    await tester.pump();
    final button = find.byType(PillButton).first;
    await tester.ensureVisible(button);
    await tester.pump();
    await tester.tap(button);
    await _until(tester, () => find.byType(SecretField).evaluate().isEmpty);
  }

  testWidgets('Merge Import under Newer wins says what it merged and asks '
      'nothing', (tester) async {
    await conflicted(tester);
    expect(find.textContaining('Newer wins keeps'), findsOneWidget);
    await merge(tester);
    expect(find.text('3 records merged'), findsOneWidget);
    expect(find.byType(ConflictsScreen), findsNothing);
    expect(_row('conflicts'), findsNothing);
  });

  testWidgets('Merge Import under Ask me opens the Conflicts, and each pick '
      'settles one', (tester) async {
    final c = await conflicted(tester);
    await _tap(tester, find.text('Ask me'));
    expect(find.textContaining('Ask me lists'), findsOneWidget);
    await merge(tester);
    await _until(tester, () => find.text('Flagged').evaluate().isNotEmpty);
    expect(find.text('Merge Import · 3 to review'), findsOneWidget);

    Future<void> show(String title) async {
      if (find.widgetWithText(NavRow, title).evaluate().isNotEmpty) {
        await _tap(tester, find.widgetWithText(NavRow, title));
      }
    }

    Finder on(String side, String text) => find.descendant(
      of: find.byKey(Key('conflict.$side')),
      matching: find.textContaining(text),
    );
    await show('Dinner');
    expect(find.text('Expense · Thu, Dec 10'), findsOneWidget);
    expect(find.text('Account · Due Day changed on both'), findsOneWidget);
    expect(on('thisPhone', '180.00'), findsOneWidget);
    expect(on('backup', '210.00'), findsOneWidget);
    expect(on('backup', 'Cash'), findsOneWidget);
    expect(on('backup', 'Edited Dec 12'), findsOneWidget);
    await tester.tap(_row('useBackups'));
    await _until(
      tester,
      () => find.text('Merge Import · 2 to review').evaluate().isNotEmpty,
    );

    await show('Visa');
    expect(on('thisPhone', 'Due Day: 21'), findsOneWidget);
    expect(on('backup', 'Due Day: 22'), findsOneWidget);
    // What is the same isn't listed.
    expect(on('backup', 'Statement'), findsNothing);
    await tester.tap(_row('keepMine'));
    await _until(
      tester,
      () => find.text('Merge Import · 1 to review').evaluate().isNotEmpty,
    );

    expect(
      find.text('Deleted on this phone · edited in the Backup'),
      findsOneWidget,
    );
    expect(on('thisPhone', 'Deleted'), findsOneWidget);
    expect(on('backup', '95.00'), findsOneWidget);
    // It waits, also from the Security screen.
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    await _tap(tester, _row('conflicts'));
    await tester.tap(_row('useBackups'));
    await _until(
      tester,
      () => find.text('Nothing left to review').evaluate().isNotEmpty,
    );
    final items = (await tester.runAsync(() async {
      final db = c.read(databaseProvider);
      return {
        for (final l in await db.select(db.legs).get()) l.amount,
        for (final a in await db.select(db.accounts).get()) a.dueDay,
      };
    }))!;
    expect(items, containsAll(<int>[-21000, -9500, 21]));
  });

  testWidgets('Arabic on a small phone: Merge Import and Conflicts '
      'fit', (tester) async {
    await conflicted(tester, language: 'ar', small: true);
    final ask = find.text('اسألني');
    await tester.scrollUntilVisible(
      ask,
      80,
      scrollable: find.byType(Scrollable).last,
    );
    await _tap(tester, ask);
    await tester.scrollUntilVisible(
      _row('mergeImport'),
      -80,
      scrollable: find.byType(Scrollable).last,
    );
    await merge(tester);
    await _until(tester, () => find.text('مُعلَّم').evaluate().isNotEmpty);
    expectRtl(tester, ConflictsScreen);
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
